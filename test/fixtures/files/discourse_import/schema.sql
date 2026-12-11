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

CREATE TABLE users (
  id integer PRIMARY KEY,
  username varchar(60) NOT NULL,
  username_lower varchar(60) NOT NULL UNIQUE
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

CREATE TABLE category_users (
  id serial PRIMARY KEY,
  category_id integer NOT NULL,
  user_id integer NOT NULL,
  notification_level integer NOT NULL,
  last_seen_at timestamp
);

CREATE TABLE tag_users (
  id serial PRIMARY KEY,
  tag_id integer NOT NULL,
  user_id integer NOT NULL,
  notification_level integer NOT NULL,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE notifications (
  id serial PRIMARY KEY,
  notification_type integer NOT NULL,
  user_id integer NOT NULL,
  data varchar(1000) NOT NULL DEFAULT '{}',
  read boolean NOT NULL DEFAULT false,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL,
  topic_id integer,
  post_number integer,
  post_action_id integer,
  high_priority boolean NOT NULL DEFAULT false
);

CREATE TABLE drafts (
  id serial PRIMARY KEY,
  user_id integer NOT NULL,
  draft_key varchar NOT NULL,
  data text NOT NULL,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL,
  sequence bigint NOT NULL DEFAULT 0,
  revisions integer NOT NULL DEFAULT 1,
  owner varchar
);

-- From Discourse's poll plugin (plugins/poll/app/models).
CREATE TABLE polls (
  id serial PRIMARY KEY,
  post_id bigint,
  name varchar NOT NULL DEFAULT 'poll',
  close_at timestamp,
  type integer NOT NULL DEFAULT 0,
  status integer NOT NULL DEFAULT 0,
  results integer NOT NULL DEFAULT 0,
  visibility integer NOT NULL DEFAULT 0,
  min integer,
  max integer,
  step integer,
  anonymous_voters integer,
  chart_type integer NOT NULL DEFAULT 0,
  groups varchar,
  title varchar,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE poll_options (
  id serial PRIMARY KEY,
  poll_id bigint,
  digest varchar NOT NULL,
  html text NOT NULL,
  anonymous_votes integer,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE poll_votes (
  poll_id bigint,
  poll_option_id bigint,
  user_id bigint,
  rank integer NOT NULL DEFAULT 0,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE TABLE site_settings (
  id serial PRIMARY KEY,
  name varchar NOT NULL,
  data_type integer NOT NULL,
  value text,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);
