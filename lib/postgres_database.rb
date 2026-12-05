# The connection settings for the Postgres database, in one place.
# config/database.yml uses them when the app runs on Postgres. The
# postgres:load_tables and postgres:finish_schema tasks use them to open a
# Postgres connection even while the app (database_adapter "mysql") still runs
# on MySQL.
module PostgresDatabase
  module_function

  def host = Exercism.config.postgres_master_endpoint
  def port = Exercism.config.postgres_port
  def username = "exercism"
  def password = Exercism.secrets.postgres_password

  def database_name(env = Rails.env)
    case env.to_s
    when "development" then "exercism_pg_development"
    when "test" then TestSuffix.database_name.sub(/\Aexercism_test/, "exercism_pg_test")
    else "exercism"
    end
  end

  def config(env = Rails.env)
    {
      adapter: "postgresql", encoding: "unicode", pool: 50, connect_timeout: 5,
      host:, port:, username:, password:, database: database_name(env)
    }
  end

  # Makes Postgres the only database this process connects to. The MySQL
  # connection is replaced before it has been opened.
  def connect!(env = Rails.env)
    db_config = ActiveRecord::DatabaseConfigurations::HashConfig.new(env.to_s, "primary", config(env))
    ActiveRecord::Base.establish_connection(db_config)
    ActiveRecord::Base.connection
    db_config
  end
end
