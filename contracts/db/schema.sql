-- DB contract — EXAMPLE for English Tutor. The shape of the data every feature shares.
-- PM-gated. Change via a contracts/ PR + a numbered file in db/migrations/.

CREATE TABLE users (
    id            UUID PRIMARY KEY,
    email         TEXT UNIQUE NOT NULL,
    target_level  TEXT,            -- e.g. 'IELTS-6.5'
    deadline      DATE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE lessons (
    id            UUID PRIMARY KEY,
    path_order    INT NOT NULL,    -- position on the learning path
    title         TEXT NOT NULL,
    part_count    INT NOT NULL DEFAULT 3
);

CREATE TABLE sessions (
    id            UUID PRIMARY KEY,
    user_id       UUID NOT NULL REFERENCES users(id),
    lesson_id     UUID NOT NULL REFERENCES lessons(id),
    started_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    ended_at      TIMESTAMPTZ
);

CREATE TABLE scores (
    id            UUID PRIMARY KEY,
    session_id    UUID NOT NULL REFERENCES sessions(id),
    -- 6 dimensions (IELTS/CEFR-style); 0..9 scale
    fluency       NUMERIC(2,1),
    pronunciation NUMERIC(2,1),
    grammar       NUMERIC(2,1),
    vocabulary    NUMERIC(2,1),
    coherence     NUMERIC(2,1),
    interaction   NUMERIC(2,1),
    passed        BOOLEAN NOT NULL
);

CREATE TABLE unlocks (
    user_id       UUID NOT NULL REFERENCES users(id),
    lesson_id     UUID NOT NULL REFERENCES lessons(id),
    unlocked_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, lesson_id)
);
