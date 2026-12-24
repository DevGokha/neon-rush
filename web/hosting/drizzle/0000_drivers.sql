CREATE TABLE drivers (
 owner TEXT NOT NULL,
 name TEXT NOT NULL,
 salt TEXT NOT NULL,
 verifier TEXT NOT NULL,
 data TEXT NOT NULL,
 version INTEGER NOT NULL DEFAULT 0,
 PRIMARY KEY(owner,name)
);
--> statement-breakpoint
CREATE TABLE sessions (
 id TEXT PRIMARY KEY, owner TEXT NOT NULL, name TEXT NOT NULL, expires INTEGER NOT NULL
);
