// @generated automatically by Diesel CLI.

diesel::table! {
    customers (id) {
        #[auto_increment]
        id -> Bigint,
        #[max_length = 120]
        name -> Varchar,
        #[max_length = 180]
        email -> Nullable<Varchar>,
        active -> Bool,
        created_at -> Timestamp,
    }
}

diesel::table! {
    orders (id) {
        #[auto_increment]
        id -> Bigint,
        customer_id -> Bigint,
        total -> Decimal,
        note -> Nullable<Text>,
        created_at -> Timestamp,
    }
}

diesel::joinable!(orders -> customers (customer_id));

diesel::allow_tables_to_appear_in_same_query!(customers, orders,);
