// @generated automatically by Diesel CLI.

diesel::table! {
    customers (id) {
        id -> Int8,
        #[max_length = 120]
        name -> Varchar,
        #[max_length = 180]
        email -> Nullable<Varchar>,
        active -> Bool,
        created_at -> Timestamptz,
    }
}

diesel::table! {
    orders (id) {
        id -> Int8,
        customer_id -> Int8,
        total -> Numeric,
        note -> Nullable<Text>,
        created_at -> Timestamptz,
    }
}

diesel::joinable!(orders -> customers (customer_id));

diesel::allow_tables_to_appear_in_same_query!(customers, orders,);
