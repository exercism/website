# Command Pattern with Mandate

> **Related Documentation**: See [`API.md`](./API.md) and [`SPI.md`](./SPI.md) for how commands are used in API and SPI controllers.

The `/app/commands` directory contains command objects that encapsulate business logic using the Mandate gem. This pattern promotes:

- Single Responsibility Principle
- Testable business logic separation from controllers
- Consistent error handling and callbacks

## Command Structure

Commands follow a consistent pattern:

```ruby
class User::Update
  include Mandate
  include Mandate::Callbacks  # Optional, for success/failure callbacks

  initialize_with :user, :params  # Defines constructor parameters

  def call  # Single public method that performs the operation
    some_guard!
    SomeModel.create(...).tap do |model|
      exec_callbacks!(model)
    end
  end

  private
  # Helper methods - use bang methods (foobar!) for anything that DOES something
  # Use normal methods for memoized values

  def some_guard!
    raise SomeError if invalid_condition?
  end

  memoize  # Caches the result of expensive operations
  def errors
    # Validation logic
  end
end
```

**Key principles:**

- The `call` method should be short and rely on memoized values and private methods
- Use `tap` to always return the created object when appropriate
- Use bang methods (`foobar!`) for anything that performs actions
- Use normal methods for memoized computed values
- Lock records with a `with_lock` block (`thread.with_lock do ... end`), which opens the transaction and returns the block's value. Don't call `lock!` inside `ActiveRecord::Base.transaction`. Keep each lock as short as possible: lock only the record being checked or changed, and do the rest (such as atomic `update_all` counters, or changes that only affect the user) after the block.
- Only the `call` method should be public

## Writing `call`

`call` should read as the list of things the command does. It can start with guard clauses, which return early. After those, each line is a plain call to a step, with no `if`, `unless` or `case`. Each step decides for itself whether to act, by returning early at its top.

```ruby
def call
  return :skipped if author.trusted?

  record_check!
  flag_if_needed!
  update_record!
  retry_later!

  status
end

private
def flag_if_needed!
  return unless status == :flagged

  Moderation::Flag.(content, author, jev_result, record:)
end
```

Avoid `flag! if status == :flagged` or `update_record! if record` inside `call`.

## Private methods

- **Bang methods do things.** A method that writes, creates, sends, defers or flags ends in `!` (`close_open_items!`, `log_action!`). A method that only returns a value has no bang.
- **Memoize values, don't store them in locals.** If a value comes from a method, or is used more than once, make it a `memoize`d method. Don't assign it to a local first (`scores = request_scores`).
- **Read old values before you change them.** `memoize` is lazy, so a memoized value is worked out the first time it's used. If it must be read before the command changes it (such as a user's previous status), use it in a guard at the top of `call`.
- **Name your conditions.** Replace comparisons such as `new_status == "purgatory"` with a predicate method such as `entering_purgatory?`, so the code says what it means.
- **Group the one-line methods at the bottom.** Put multi-line methods first. Then put every one-line method (`def x = ...`) together at the end, with memoized one-liners last. Mixing the two is hard to read.

## Initializer blocks

`initialize_with` takes a block that runs at the end of the constructor. Use it only to set up arguments that depend on each other. For example, a command can take either a record, or an author and some text:

```ruby
initialize_with record: nil, author: nil, content: nil do
  if record
    @author ||= record.moderation_author
    @content ||= record.moderation_text
  end

  raise ArgumentError, "Pass a record, or an author and content" unless author && content
end
```

Don't use the block to capture state for later. Use a memoized method instead.

## Calling other areas

When a command uses another area of the app (such as moderation, notifications or payments), it makes one call to that area's entry point and uses the answer. The details stay inside that area's own commands. For example, `Mentor::Discussion::Create` only calls `Moderation::CheckContent.(author: mentor, content: content_markdown)` and creates the post with the status it returns. Everything else in that file is about mentoring.

An entry point always returns a value. It never returns `nil`, so that callers don't need nil checks.

## Namespaces

A command's namespace is whoever does the action, not the thing it acts on. Moderation disables users and flags posts, so those commands are `Moderation::UpdateUserStatus` and `Moderation::Flag`, not `User::...` or `Mentor::DiscussionPost::...`.

## Calling Commands

Commands are invoked using the `.()` syntax:

```ruby
# Simple call
result = User::Update.call(current_user, params)

# With callbacks (common in API controllers)
cmd = User::Update.call(current_user, params)
cmd.on_success { render json: {} }
cmd.on_failure { |errors| render_400(:failed_validations, errors: errors) }
```

## Skipping a deferred command early

If a cheap check can show that a deferred command has nothing to do, the command overrides `self.defer`, returns early there, and otherwise calls `super`.
No job is queued for nothing, and callers call `.defer(...)` inline without repeating the check.

```ruby
class LinkTitle::FetchForContent
  include Mandate

  def self.defer(record, ...)
    return unless record.content_markdown.match?(LINK)

    super
  end
end
```

`defer` then returns `nil` when it queues nothing, so a caller that passes the job on in `prereq_jobs` has to allow for that.

## Key Patterns

- **`initialize_with`**: Defines constructor parameters
  - **Positional params**: For required parameters (e.g., `:user, :exercise`)
  - **Named params**: For optional parameters (e.g., `page: 1, per: 20`)
  - **`Mandate::NO_DEFAULT`**: For rare situations where a named parameter is required but has no sensible default
- **`memoize`**: Caches expensive computations like validation results
- **`call`**: Single public method that performs the main operation
- **Error handling**: Raise exceptions rather than using framework-specific methods like `abort!`
- **Callbacks**: `.on_success` and `.on_failure` for handling results

## Common Command Types

- **Create commands**: `User::Create`, `Solution::Create`
- **Update commands**: `User::Update`, `Exercise::Update`
- **Query commands**: `Solution::Search`, `User::RetrieveAuthored`
- **Processing commands**: `Ansi::RenderHTML`, `Markdown::Parse`
