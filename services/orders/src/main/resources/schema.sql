create table if not exists orders (
    id       bigint generated always as identity primary key,
    customer text not null,
    amount   int  not null,
    receipt  text not null,
    cluster  text not null,
    made_at  timestamptz not null default now()
);
