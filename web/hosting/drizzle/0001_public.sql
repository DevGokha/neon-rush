CREATE UNIQUE INDEX driver_names ON drivers(name);
--> statement-breakpoint
CREATE TABLE auth_limits (
 bucket TEXT PRIMARY KEY,
 hits INTEGER NOT NULL,
 expires INTEGER NOT NULL
);
--> statement-breakpoint
CREATE INDEX limit_expiry ON auth_limits(expires);
--> statement-breakpoint
CREATE INDEX session_expiry ON sessions(expires);
