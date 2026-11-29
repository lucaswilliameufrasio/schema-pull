import { relations } from "drizzle-orm/relations";
import { customers, orders } from "./schema";

export const ordersRelations = relations(orders, ({one}) => ({
	customer: one(customers, {
		fields: [orders.customer_id],
		references: [customers.id]
	}),
}));

export const customersRelations = relations(customers, ({many}) => ({
	orders: many(orders),
}));