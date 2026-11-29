// @generated automatically by Diesel CLI.

diesel::table! {
    customers (id) {
        id -> Nullable<Integer>,
        name -> Text,
        email -> Nullable<Text>,
        active -> Bool,
        created_at -> Timestamp,
    }
}

diesel::table! {
    orders (id) {
        id -> Nullable<Integer>,
        customer_id -> Integer,
        total -> Double,
        note -> Nullable<Text>,
        created_at -> Timestamp,
    }
}

diesel::joinable!(orders -> customers (customer_id));

diesel::allow_tables_to_appear_in_same_query!(customers, orders,);
