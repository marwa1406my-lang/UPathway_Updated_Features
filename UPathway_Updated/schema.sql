-- UPathway relational schema (PostgreSQL)
-- Demo front-end currently stores data in browser localStorage; this schema is for a future backend.
CREATE TABLE students (
  student_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  full_name VARCHAR(120) NOT NULL,
  age SMALLINT CHECK (age BETWEEN 10 AND 25),
  gender VARCHAR(20) NOT NULL DEFAULT 'unspecified' CHECK (gender IN ('female','male','unspecified')),
  city VARCHAR(100),
  school_grade VARCHAR(60),
  academic_goal TEXT,
  interests TEXT,
  specialties TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE opportunity_categories (
  category_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name_ar VARCHAR(100) NOT NULL,
  name_en VARCHAR(100),
  UNIQUE(name_ar)
);

CREATE TABLE opportunities (
  opportunity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  category_id BIGINT REFERENCES opportunity_categories(category_id) ON DELETE SET NULL,
  name VARCHAR(180) NOT NULL,
  description TEXT NOT NULL,
  organizer VARCHAR(180),
  min_age SMALLINT CHECK (min_age >= 0),
  max_age SMALLINT CHECK (max_age >= min_age),
  eligible_grades JSONB NOT NULL DEFAULT '[]',
  gender_eligibility VARCHAR(20) NOT NULL DEFAULT 'all'
    CHECK (gender_eligibility IN ('female','male','all')),
  academic_requirements TEXT,
  registration_open_date DATE,
  registration_deadline DATE,
  location VARCHAR(180),
  delivery_format VARCHAR(30) CHECK (delivery_format IN ('online','in_person','hybrid','unspecified')),
  registration_status VARCHAR(30) NOT NULL DEFAULT 'unverified',
  official_registration_url TEXT,
  is_verified BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (registration_deadline IS NULL OR registration_open_date IS NULL OR registration_deadline >= registration_open_date)
);

CREATE TABLE skills (
  skill_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE student_skills (
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  skill_id BIGINT NOT NULL REFERENCES skills(skill_id) ON DELETE CASCADE,
  proficiency VARCHAR(20) CHECK (proficiency IN ('beginner','intermediate','advanced')),
  PRIMARY KEY(student_id, skill_id)
);

CREATE TABLE opportunity_requirements (
  opportunity_id BIGINT NOT NULL REFERENCES opportunities(opportunity_id) ON DELETE CASCADE,
  skill_id BIGINT NOT NULL REFERENCES skills(skill_id) ON DELETE CASCADE,
  is_mandatory BOOLEAN NOT NULL DEFAULT FALSE,
  minimum_proficiency VARCHAR(20),
  PRIMARY KEY(opportunity_id, skill_id)
);

CREATE TABLE student_achievements (
  achievement_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  title VARCHAR(180) NOT NULL,
  category VARCHAR(60) NOT NULL,
  achievement_date DATE,
  description TEXT,
  issuing_organization VARCHAR(180),
  document_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE saved_opportunities (
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  opportunity_id BIGINT NOT NULL REFERENCES opportunities(opportunity_id) ON DELETE CASCADE,
  saved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY(student_id, opportunity_id)
);

CREATE TABLE readiness_assessments (
  assessment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  opportunity_id BIGINT NOT NULL REFERENCES opportunities(opportunity_id) ON DELETE CASCADE,
  compatibility_score NUMERIC(5,2) CHECK (compatibility_score BETWEEN 0 AND 100),
  eligibility_status VARCHAR(30) NOT NULL,
  readiness_level VARCHAR(30),
  strengths JSONB NOT NULL DEFAULT '[]',
  gaps JSONB NOT NULL DEFAULT '[]',
  next_steps JSONB NOT NULL DEFAULT '[]',
  assessed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE recommended_pathways (
  pathway_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  title VARCHAR(180) NOT NULL DEFAULT 'Recommended pathway',
  generation_method VARCHAR(40) NOT NULL DEFAULT 'rule_based',
  generated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE personal_pathways (
  pathway_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  title VARCHAR(180) NOT NULL DEFAULT 'My personal pathway',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Pathway stages can belong to either pathway type; exactly one parent must be set.
CREATE TABLE pathway_stages (
  stage_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  recommended_pathway_id BIGINT REFERENCES recommended_pathways(pathway_id) ON DELETE CASCADE,
  personal_pathway_id BIGINT REFERENCES personal_pathways(pathway_id) ON DELETE CASCADE,
  opportunity_id BIGINT REFERENCES opportunities(opportunity_id) ON DELETE SET NULL,
  title VARCHAR(180) NOT NULL,
  description TEXT,
  suggested_period VARCHAR(100),
  student_notes TEXT,
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK ((recommended_pathway_id IS NOT NULL)::int + (personal_pathway_id IS NOT NULL)::int = 1)
);

CREATE INDEX idx_opportunities_category ON opportunities(category_id);
CREATE INDEX idx_opportunities_age ON opportunities(min_age, max_age);
CREATE INDEX idx_achievements_student_date ON student_achievements(student_id, achievement_date DESC);
CREATE INDEX idx_pathway_stages_recommended ON pathway_stages(recommended_pathway_id, sort_order);
CREATE INDEX idx_pathway_stages_personal ON pathway_stages(personal_pathway_id, sort_order);


-- Extended UPathway learning, skill development and engagement modules
CREATE TABLE interest_assessments (
  interest_assessment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  results JSONB NOT NULL DEFAULT '{}',
  assessed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE student_skill_levels (
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  skill_id BIGINT NOT NULL REFERENCES skills(skill_id) ON DELETE CASCADE,
  proficiency_level SMALLINT NOT NULL CHECK (proficiency_level BETWEEN 1 AND 5),
  is_developing BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY(student_id, skill_id)
);

CREATE TABLE student_applications (
  application_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  opportunity_id BIGINT NOT NULL REFERENCES opportunities(opportunity_id) ON DELETE CASCADE,
  application_status VARCHAR(40) NOT NULL DEFAULT 'discovered',
  notes TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(student_id, opportunity_id)
);

CREATE TABLE student_goals (
  goal_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  title VARCHAR(180) NOT NULL,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  points_awarded INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at TIMESTAMPTZ
);

CREATE TABLE student_projects (
  project_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  title VARCHAR(180) NOT NULL,
  field VARCHAR(120),
  description TEXT,
  project_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE student_academic_notes (
  note_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  note_type VARCHAR(60) NOT NULL,
  title VARCHAR(180) NOT NULL,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE student_collaboration_interests (
  collaboration_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
  interest_type VARCHAR(60) NOT NULL,
  field VARCHAR(120) NOT NULL,
  description TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
