import { sqliteTable, AnySQLiteColumn, integer, text, numeric, index, foreignKey } from "drizzle-orm/sqlite-core"
  import { sql } from "drizzle-orm"

export const customers = sqliteTable("customers", {
	id: integer().primaryKey({ autoIncrement: true }),
	name: text().notNull(),
	email: text(),
	active: numeric().default(1).notNull(),
	created_at: numeric().default(sql`(CURRENT_TIMESTAMP)`).notNull(),
});

export const orders = sqliteTable("orders", {
	id: integer().primaryKey({ autoIncrement: true }),
	customer_id: integer().notNull().references(() => customers.id),
	total: numeric().notNull(),
	note: text(),
	created_at: numeric().default(sql`(CURRENT_TIMESTAMP)`).notNull(),
},
(table) => [
	index("orders_customer_id_idx").on(table.customer_id),
]);

