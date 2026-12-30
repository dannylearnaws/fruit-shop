create table if not exists cart (
    customer text not null,
    product  int  not null
);
create index if not exists cart_customer on cart (customer);
