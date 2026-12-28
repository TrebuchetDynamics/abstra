-- Schema captured from a newly initialized v8 database at d6a6248.
CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  accent_color TEXT NOT NULL,
  icon_name TEXT NOT NULL
);

CREATE TABLE subjects (
  id TEXT PRIMARY KEY,
  category_id TEXT NOT NULL,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
);

CREATE TABLE questions (
  id TEXT PRIMARY KEY,
  subject_id TEXT NOT NULL,
  text TEXT NOT NULL,
  options TEXT NOT NULL,
  correct_index INTEGER NOT NULL,
  FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE
);

CREATE TABLE quiz_attempts (
  id TEXT PRIMARY KEY,
  category_id TEXT NOT NULL,
  date INTEGER NOT NULL,
  score INTEGER NOT NULL,
  total_questions INTEGER NOT NULL,
  time_taken INTEGER NOT NULL,
  missed_question_ids TEXT NOT NULL,
  FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
);

CREATE TABLE installed_dlc (
  catalog_id TEXT PRIMARY KEY,
  version REAL NOT NULL DEFAULT 1.0,
  installed_at INTEGER NOT NULL
);

CREATE TABLE answer_log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  attempt_id TEXT NOT NULL,
  question_id TEXT NOT NULL,
  question_index INTEGER NOT NULL,
  selected_index INTEGER NOT NULL,
  correct_index INTEGER NOT NULL,
  is_correct INTEGER NOT NULL,
  time_ms INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE TABLE concepts (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  domains TEXT NOT NULL,
  difficulty INTEGER NOT NULL,
  summary TEXT NOT NULL,
  intuition TEXT NOT NULL DEFAULT '',
  canonical_example TEXT NOT NULL DEFAULT '',
  why_it_happens TEXT NOT NULL DEFAULT '',
  common_mistake TEXT NOT NULL DEFAULT '',
  applications TEXT NOT NULL DEFAULT '[]',
  tags TEXT NOT NULL DEFAULT '[]',
  pack_id TEXT NOT NULL DEFAULT 'core_reasoning'
);

CREATE TABLE concept_relationships (
  source_concept_id TEXT NOT NULL,
  target_concept_id TEXT NOT NULL,
  type TEXT NOT NULL,
  pack_id TEXT NOT NULL DEFAULT 'core_reasoning',
  PRIMARY KEY (source_concept_id, target_concept_id, type),
  FOREIGN KEY (source_concept_id) REFERENCES concepts (id) ON DELETE CASCADE,
  FOREIGN KEY (target_concept_id) REFERENCES concepts (id) ON DELETE CASCADE
);

CREATE TABLE exercises (
  id TEXT PRIMARY KEY,
  type TEXT NOT NULL,
  primary_concept_ids TEXT NOT NULL,
  secondary_concept_ids TEXT NOT NULL DEFAULT '[]',
  difficulty INTEGER NOT NULL,
  domains TEXT NOT NULL,
  prompt TEXT NOT NULL,
  choices TEXT NOT NULL DEFAULT '[]',
  answers TEXT NOT NULL DEFAULT '[]',
  explanation TEXT NOT NULL DEFAULT '',
  transfer_domains TEXT NOT NULL DEFAULT '[]',
  payload TEXT NOT NULL DEFAULT '{}',
  pack_id TEXT NOT NULL DEFAULT 'core_reasoning'
);

CREATE TABLE exercise_concepts (
  exercise_id TEXT NOT NULL,
  concept_id TEXT NOT NULL,
  role TEXT NOT NULL,
  PRIMARY KEY (exercise_id, concept_id, role),
  FOREIGN KEY (exercise_id) REFERENCES exercises (id) ON DELETE CASCADE,
  FOREIGN KEY (concept_id) REFERENCES concepts (id) ON DELETE CASCADE
);

CREATE INDEX index_exercise_concepts_concept
  ON exercise_concepts (concept_id, role);

CREATE TABLE concept_mastery (
  concept_id TEXT PRIMARY KEY,
  exposure_count INTEGER NOT NULL DEFAULT 0,
  recognition_score REAL NOT NULL DEFAULT 0.0,
  discrimination_score REAL NOT NULL DEFAULT 0.0,
  application_score REAL NOT NULL DEFAULT 0.0,
  transfer_score REAL NOT NULL DEFAULT 0.0,
  retrieval_strength REAL NOT NULL DEFAULT 0.0,
  stability REAL NOT NULL DEFAULT 0.0,
  difficulty REAL NOT NULL DEFAULT 5.0,
  last_reviewed_at INTEGER,
  next_review_at INTEGER,
  lapses INTEGER NOT NULL DEFAULT 0,
  confidence_calibration REAL NOT NULL DEFAULT 0.0,
  confidence_observation_count INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY (concept_id) REFERENCES concepts (id) ON DELETE CASCADE
);

CREATE INDEX index_concept_mastery_next_review
  ON concept_mastery (next_review_at);

CREATE TABLE review_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id TEXT NOT NULL,
  concept_id TEXT NOT NULL,
  exercise_type TEXT NOT NULL,
  domain TEXT NOT NULL,
  exercise_difficulty INTEGER NOT NULL,
  correct INTEGER NOT NULL,
  response_latency_ms INTEGER NOT NULL,
  confidence REAL,
  reviewed_at INTEGER NOT NULL,
  FOREIGN KEY (exercise_id) REFERENCES exercises (id) ON DELETE CASCADE,
  FOREIGN KEY (concept_id) REFERENCES concepts (id) ON DELETE CASCADE
);

CREATE INDEX index_review_history_concept_date
  ON review_history (concept_id, reviewed_at DESC);

CREATE TABLE content_packs (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  version TEXT NOT NULL,
  schema_version INTEGER NOT NULL,
  locale TEXT NOT NULL,
  installed_at INTEGER NOT NULL
);

-- An installed pack, reviews with and without confidence, and a prior quiz.
INSERT INTO categories VALUES ('math', 'Math', '#3F51B5', 'calculate');
INSERT INTO subjects VALUES ('arithmetic', 'math', 'Arithmetic', 'Basic operations');
INSERT INTO questions VALUES
  ('sum', 'arithmetic', '5 + 8', '["12","13","14"]', 1),
  ('difference', 'arithmetic', '18 - 4', '["14","15","16"]', 0);
INSERT INTO quiz_attempts VALUES
  ('quiz_01', 'math', 1798460012000, 1, 2, 50, '["sum"]');
INSERT INTO answer_log VALUES
  (27, 'quiz_01', 'sum', 0, 2, 1, 0, 18000, 1798459980000),
  (28, 'quiz_01', 'difference', 1, 0, 0, 1, 32000, 1798460012000);
INSERT INTO installed_dlc VALUES ('quantitative_quizzes', 1.2, 1798459870000);
INSERT INTO content_packs VALUES
  ('core_reasoning', 'Core Reasoning', '0.20.0', 1, 'en', 1798472938837);
INSERT INTO concepts (id, name, domains, difficulty, summary) VALUES
  ('probability', 'Probability', '["statistics"]', 1, 'A measure of uncertainty.'),
  ('abstraction', 'Abstraction', '["logic"]', 1, 'A simplified representation.');
INSERT INTO concept_relationships VALUES
  ('probability', 'abstraction', 'RELATED_TO', 'core_reasoning');
INSERT INTO exercises
  (id, type, primary_concept_ids, difficulty, domains, prompt, choices, answers, explanation)
VALUES
  ('abstraction_software_001', 'recognition', '["abstraction"]', 1,
   '["software_engineering"]', 'An API hides internal details. Which concept?',
   '["abstraction","probability"]', '["abstraction"]', 'The interface hides details.'),
  ('probability_weather_001', 'recognition', '["probability"]', 1,
   '["weather"]', 'A forecast gives a 30% chance of rain. Which concept?',
   '["probability","abstraction"]', '["probability"]', 'The forecast quantifies uncertainty.');
INSERT INTO exercise_concepts VALUES
  ('abstraction_software_001', 'abstraction', 'primary'),
  ('probability_weather_001', 'probability', 'primary');
INSERT INTO concept_mastery VALUES
  ('abstraction', 2, 0.57, 0.3, 0.42, 0.18, 0.67, 2.23, 5.3,
   1798475515109, 1798572715109, 1, 0.25, 2),
  ('probability', 1, 0.165, 0, 0, 0, 0.28875, 1.2356, 4.835,
   1798475700000, 1798572900000, 0, 0, 0);
INSERT INTO review_history VALUES
  (41, 'abstraction_software_001', 'abstraction', 'recognition',
   'software_engineering', 1, 0, 130000, 0.25, 1798391200000),
  (42, 'abstraction_software_001', 'abstraction', 'recognition',
   'software_engineering', 1, 1, 4961, 0.75, 1798475515109),
  (43, 'probability_weather_001', 'probability', 'recognition',
   'weather', 1, 1, 7184, NULL, 1798475700000);
