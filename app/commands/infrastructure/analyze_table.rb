class Infrastructure::AnalyzeTable
  include Mandate

  initialize_with :table_name

  def call
    statement = DatabaseAdapter.postgres? ? "ANALYZE #{table_name}" : "ANALYZE TABLE #{table_name}"
    ActiveRecord::Base.connection.execute("#{statement};")
  end
end
