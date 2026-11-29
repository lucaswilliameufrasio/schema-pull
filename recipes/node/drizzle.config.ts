import { defineConfig } from "drizzle-kit";

const dialect = process.env.SCHEMA_PULL_DIALECT;
const url = process.env.DATABASE_URL;
const out = process.env.SCHEMA_PULL_OUT;

if (dialect !== "postgresql" && dialect !== "mysql" && dialect !== "sqlite") {
  throw new Error("SCHEMA_PULL_DIALECT must be postgresql, mysql, or sqlite");
}

if (!url) {
  throw new Error("DATABASE_URL is required");
}

if (!out) {
  throw new Error("SCHEMA_PULL_OUT is required");
}

const postgresOnly =
  dialect === "postgresql"
    ? {
        schemaFilter: ["public"],
      }
    : {};

export default defineConfig({
  dialect,
  dbCredentials: { url },
  out,
  introspect: { casing: "preserve" },
  ...postgresOnly,
});
