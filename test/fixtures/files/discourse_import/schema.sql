-- The part of Discourse's database that the import reads, with Discourse's
-- table and column names and types (from the schema notes at the bottom of
-- each model in discourse/discourse, app/models). Tests load it into a
-- schema of their own and fill it with rows.
CREATE TABLE categories (
  id integer PRIMARY KEY,
  name varchar(50) NOT NULL,
  slug varchar NOT NULL,
  parent_category_id integer,
  topic_id integer,
  read_restricted boolean NOT NULL DEFAULT false
);

CREATE TABLE topics (
  id integer PRIMARY KEY,
  title varchar NOT NULL,
  slug varchar,
  user_id integer,
  category_id integer,
  archetype varchar NOT NULL DEFAULT 'regular',
  visible boolean NOT NULL DEFAULT true,
  closed boolean NOT NULL DEFAULT false,
  archived boolean NOT NULL DEFAULT false,
  pinned_at timestamp,
  pinned_until timestamp,
  deleted_at timestamp,
  views integer NOT NULL DEFAULT 0,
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
  action_code varchar,
  reply_to_post_number integer,
  hidden boolean NOT NULL DEFAULT false,
  hidden_at timestamp,
  user_deleted boolean NOT NULL DEFAULT false,
  deleted_at timestamp,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE post_revisions (
  id serial PRIMARY KEY,
  post_id integer,
  user_id integer,
  number integer,
  modifications text,
  hidden boolean NOT NULL DEFAULT false,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE post_actions (
  id serial PRIMARY KEY,
  post_id integer NOT NULL,
  user_id integer NOT NULL,
  post_action_type_id integer NOT NULL,
  deleted_at timestamp,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE tags (
  id integer PRIMARY KEY,
  name varchar NOT NULL
);

CREATE TABLE topic_tags (
  topic_id integer NOT NULL,
  tag_id integer NOT NULL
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

CREATE TABLE discourse_solved_solved_topics (
  id serial PRIMARY KEY,
  topic_id bigint NOT NULL,
  answer_post_id integer,
  accepter_user_id integer,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE discourse_solved_topic_answers (
  id serial PRIMARY KEY,
  solved_topic_id bigint NOT NULL,
  answer_post_id bigint NOT NULL,
  accepter_user_id bigint NOT NULL,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE topic_users (
  id serial PRIMARY KEY,
  user_id integer NOT NULL,
  topic_id integer NOT NULL,
  posted boolean NOT NULL DEFAULT false,
  last_read_post_number integer,
  last_visited_at timestamp,
  first_visited_at timestamp,
  notification_level integer NOT NULL DEFAULT 1,
  notifications_changed_at timestamp,
  notifications_reason_id integer,
  total_msecs_viewed integer NOT NULL DEFAULT 0
);
