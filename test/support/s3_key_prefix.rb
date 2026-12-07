# Every test run on a machine, and every parallel worker, shares the same
# LocalStack buckets, and tests write fixed keys such as the icons manifest.
# This plugin puts each run's and worker's objects under their own prefix
# (for example "my_branch-3/manifest.json"), so runs can't see each other's
# objects. The app code still reads and writes the keys it always does.
class S3KeyPrefixPlugin < Seahorse::Client::Plugin
  LIST = :list_objects_v2 # rubocop:disable Naming/VariableNumber

  class Handler < Seahorse::Client::Handler
    def call(context)
      prefix = TestSuffix.s3_key_prefix
      return @handler.(context) unless prefix

      context.params = add_prefix(context.operation_name, context.params, prefix)
      @handler.(context).tap do |response|
        if context.operation_name == LIST && response.successful?
          response.data.contents.each { |object| object.key = object.key.delete_prefix(prefix) }
        end
      end
    end

    private
    def add_prefix(operation, params, prefix)
      params = params.dup
      params[:key] = "#{prefix}#{params[:key]}" if params.key?(:key)
      params[:prefix] = "#{prefix}#{params[:prefix]}" if operation == LIST
      if params.dig(:delete, :objects)
        objects = params[:delete][:objects].map { |object| object.merge(key: "#{prefix}#{object[:key]}") }
        params[:delete] = params[:delete].merge(objects:)
      end
      params
    end
  end

  handler(Handler, step: :initialize)
end

Aws::S3::Client.add_plugin(S3KeyPrefixPlugin)
