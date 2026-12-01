# Assemblers

> **Related Documentation**: See [`serializers.md`](./serializers.md) for shaping objects, [`commands.md`](./commands.md) for business logic and retrieval, and [`forum.md`](./forum.md) for Inertia pages that have no assemblers.

An assembler builds data that is needed in two places. A page includes the data in its first render, and an API endpoint returns the same data again later, when someone pages, filters or refetches. Both call the same assembler, so they always return the same shape.

## When to write one

Write an assembler when a page and an API endpoint both need the same data. The page can be a ViewComponent, a `ReactComponents` helper or an Inertia controller's props.

- If only a page uses the data, build it in the controller with serializers.
- If only an API endpoint uses the data, build it in that endpoint.
- If several page controllers share a piece of data, use a private method in a shared base controller, a serializer or a command. Sharing between pages is not a reason for an assembler.

An assembler has a narrow job next to its neighbours:

- A **serializer** (`app/serializers/`) decides the shape of one kind of object, such as a solution or a list of solutions.
- A **command** (`app/commands/`) holds business logic, and retrieves or changes records.
- An **assembler** (`app/assemblers/`) calls commands and serializers to build the whole response that a page and an endpoint share.

## Example

The solutions on a profile are in the page's first render. The React component then calls the API to page and filter them.

The assembler (`app/assemblers/assemble_profile_solutions_list.rb`) retrieves the solutions with a command and shapes them with a serializer:

<!-- prettier-ignore -->
```ruby
class AssembleProfileSolutionsList
  include Mandate

  initialize_with :user, :params

  def self.keys
    %i[criteria order track_slug page]
  end

  def call
    SerializePaginatedCollection.(
      solutions,
      serializer: SerializeCommunitySolutions,
      meta: {
        unscoped_total: user.num_published_solutions
      }
    )
  end

  memoize
  def solutions
    Solution::SearchUserSolutions.(
      user,
      status: :published,
      criteria: params[:criteria],
      track_slug: params[:track_slug],
      order: params[:order],
      page: params[:page]
    )
  end
end
```

The page (`app/helpers/react_components/profile/community_solutions_list.rb`) gives the component its first data, and the endpoint to call afterwards:

<!-- prettier-ignore -->
```ruby
def request
  {
    endpoint: Exercism::Routes.api_profile_solutions_url(user),
    query: params.slice(*AssembleProfileSolutionsList.keys),
    options: { initial_data: AssembleProfileSolutionsList.(user, params) }
  }
end
```

The endpoint (`app/controllers/api/profiles/solutions_controller.rb`) returns the same data:

<!-- prettier-ignore -->
```ruby
def index
  render json: AssembleProfileSolutionsList.(@user, list_params)
end

private
def list_params
  params.permit(AssembleProfileSolutionsList.keys)
end
```

## Conventions

- Name the class `AssembleX`, in `app/assemblers/assemble_x.rb`. It does `include Mandate`, and is called with `.()`.
- Pass the records it needs first, and `params` last if the data can be paged or filtered: `initialize_with :user, :params`.
- If it takes `params`, list the ones it reads in `self.keys`. The page uses the list to build the component's query, and the endpoint uses it to permit params.
- For a paged list, return `SerializePaginatedCollection.(...)`. Put extra values, such as `unscoped_total`, in its `meta`.
- `memoize` methods that run a query.
- Leave the page size to the command or model, and pass `params[:per_page]` on if the caller can choose it. If the assembler pages the records itself, define a class method for the default, such as `AssembleStreamingEvents.events_per_page`, so tests can stub it.
- Inherit from `Assembler` only to use `sideload?(:item)`, which checks `params[:sideload]`. `AssembleExerciseList` uses it to add the user's solutions when the caller asks for them.
- Test it in `test/assemblers/`.

## Inertia pages

An Inertia page's controller passes its props directly. Each prop that runs a query is a lambda, so a partial reload that doesn't ask for it skips the query. Inertia sends later pages and filters of a list as visits to the same controller action, so most Inertia pages have no API endpoint to share data with, and need no assembler.

An assembler that returns several props in one hash would run before Inertia could skip any of them:

<!-- prettier-ignore -->
```ruby
# Runs the thread query on every visit, even one that asks for neither prop.
render inertia: "Forum/Home/Index", props: {
  **AssembleThreadList.(threads, current_user),
  categories: -> { visible_categories }
}
```

`Forum::HomeController` passes each one as a lambda over a memoized method. The query runs once when both props are needed, and not at all when neither is:

<!-- prettier-ignore -->
```ruby
render inertia: "Forum/Home/Index", props: {
  threads: -> { SerializePaginatedCollection.(threads, serializer: Forum::SerializeThreads) },
  thread_states: -> { thread_states },
  categories: -> { visible_categories },
  # ...
}
```
