import { mysqlTable, mysqlSchema, AnyMySqlColumn, primaryKey, unique, bigint, varchar, timestamp, index, foreignKey, decimal, text, tinyint } from "drizzle-orm/mysql-core"
import { sql } from "drizzle-orm"

export const customers = mysqlTable("customers", {
	id: bigint({ mode: "number" }).autoincrement().notNull(),
	name: varchar({ length: 120 }).notNull(),
	email: varchar({ length: 180 }),
	active: tinyint().default(1).notNull(),
	created_at: timestamp({ mode: 'string' }).defaultNow().notNull(),
},
(table) => [
	primaryKey({ columns: [table.id], name: "customers_id"}),
	unique("customers_email_key").on(table.email),
]);

export const orders = mysqlTable("orders", {
	id: bigint({ mode: "number" }).autoincrement().notNull(),
	customer_id: bigint({ mode: "number" }).notNull().references(() => customers.id),
	total: decimal({ precision: 12, scale: 2 }).notNull(),
	note: text(),
	created_at: timestamp({ mode: 'string' }).defaultNow().notNull(),
},
(table) => [
	index("orders_customer_id_idx").on(table.customer_id),
	primaryKey({ columns: [table.id], name: "orders_id"}),
]);
