create table if not exists orders (
    id    bigint generated always as identity primary key,
    fruit text not null,
    price int  not null,
    time  timestamptz not null default now()
);
