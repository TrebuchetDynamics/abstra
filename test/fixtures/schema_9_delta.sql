-- Apply after schema_8.sql. Extra objects captured from the schema 9 Android build.
ALTER TABLE concepts ADD COLUMN retired INTEGER NOT NULL DEFAULT 0 CHECK (retired IN (0, 1));
ALTER TABLE exercises ADD COLUMN retired INTEGER NOT NULL DEFAULT 0 CHECK (retired IN (0, 1));
ALTER TABLE review_history ADD COLUMN concept_name TEXT;
UPDATE review_history SET concept_name = (SELECT name FROM concepts WHERE id = review_history.concept_id);
UPDATE concepts SET retired = 1 WHERE id = 'probability';
UPDATE exercises SET retired = 1 WHERE id = 'probability_weather_001';

CREATE TABLE concept_translations (
        concept_id TEXT NOT NULL REFERENCES concepts (id),
        locale TEXT NOT NULL,
        source_hash TEXT NOT NULL,
        review TEXT NOT NULL CHECK (review IN ('pending', 'reviewed')),
        fields TEXT NOT NULL,
        PRIMARY KEY (concept_id, locale)
      );

CREATE TABLE exercise_translations (
        exercise_id TEXT NOT NULL REFERENCES exercises (id),
        locale TEXT NOT NULL,
        source_hash TEXT NOT NULL,
        review TEXT NOT NULL CHECK (review IN ('pending', 'reviewed')),
        fields TEXT NOT NULL,
        PRIMARY KEY (exercise_id, locale)
      );

CREATE VIEW active_concepts AS SELECT * FROM concepts WHERE retired = 0;

CREATE VIEW active_relationships AS
    SELECT r.* FROM concept_relationships r
    JOIN active_concepts s ON s.id = r.source_concept_id
    JOIN active_concepts t ON t.id = r.target_concept_id;

CREATE INDEX index_concepts_retired ON concepts(retired);

CREATE VIEW active_exercises AS
    SELECT e.* FROM exercises e WHERE e.retired = 0
    AND NOT EXISTS (
      SELECT 1 FROM exercise_concepts link
      JOIN concepts c ON c.id = link.concept_id
      WHERE link.exercise_id = e.id AND c.retired = 1
    )
    AND NOT EXISTS (
      SELECT 1 FROM concepts c WHERE c.retired = 1
      AND instr(e.choices, '"' || c.id || '"') > 0
    );

INSERT INTO concept_translations VALUES ('abstraction','es','old-concept-hash','pending','{"name":"Abstracción"}');
INSERT INTO exercise_translations VALUES ('abstraction_software_001','es','old-exercise-hash','pending','{"prompt":"¿Qué concepto describe este diseño?"}');
