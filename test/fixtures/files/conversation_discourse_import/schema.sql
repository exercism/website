-- The part of Discourse's database that the private messages import reads,
-- with Discourse's table and column names and types (from the schema notes
-- at the bottom of each model in discourse/discourse, app/models). Tests load
-- it into a schema of their own and fill it with rows.
CREATE TABLE users (
  id integer PRIMARY KEY,
  username varchar(60) NOT NULL,
  username_lower varchar(60) NOT NULL
);

CREATE TABLE topics (
  id integer PRIMARY KEY,
  title varchar NOT NULL,
  user_id integer,
  archetype varchar NOT NULL DEFAULT 'regular',
  subtype varchar,
  deleted_at timestamp,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE topic_allowed_users (
  id serial PRIMARY KEY,
  user_id integer NOT NULL,
  topic_id integer NOT NULL,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE posts (
  id integer PRIMARY KEY,
  topic_id integer NOT NULL,
  post_number integer NOT NULL,
  user_id integer,
  raw text NOT NULL,
  post_type integer NOT NULL DEFAULT 1,
  deleted_at timestamp,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE single_sign_on_records (
  id serial PRIMARY KEY,
  user_id integer NOT NULL,
  external_id varchar NOT NULL
);

CREATE TABLE uploads (
  id integer PRIMARY KEY,
  user_id integer NOT NULL,
  original_filename varchar NOT NULL,
  sha1 varchar(40),
  extension varchar(10),
  url varchar NOT NULL
);

CREATE TABLE topic_allowed_groups (
  id serial PRIMARY KEY,
  group_id integer NOT NULL,
  topic_id integer NOT NULL
);

CREATE TABLE group_users (
  id serial PRIMARY KEY,
  group_id integer NOT NULL,
  user_id integer NOT NULL,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);
