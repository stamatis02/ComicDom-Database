# ComicDom Database

A PostgreSQL database for a comics and art festival. It stores artists, artworks, art genres, customers, purchases, sponsors and auction invitations.

Made as a university Databases project.

## Tables

- artists - name, birthplace, age, art style
- artworks - title, artist, year, type, price
- genres and artwork_genres - many-to-many between artworks and genres
- customers - name, address, total spent, sponsor flag
- purchases - which customer bought which artwork, price and date
- customer_artist_preferences and customer_genre_preferences - what each customer likes
- sponsors - log of customers who became sponsors
- auction_invitations - invitations sent to customers for artworks

## Features

- Foreign keys, constraints and indexes
- Trigger on purchases that updates the customer's total spent and makes them a sponsor when it goes over 100,000
- Cursors for creating auction invitations
- SQL queries for analysis

## Data

The data was generated with a Python script using Faker (ComicDom_data_generator.py).

## How to run

1. Install PostgreSQL
2. Create a new database
3. Run ComicDom_full_database.sql (creates the tables, loads the data, runs the queries)

## Files

- ComicDom_full_database.sql - schema, data, queries, trigger and cursors
- ComicDom_data_generator.py - data generator
- ComicDom_ERD.png - ER diagram
- ComicDom_ERD.pgerd - ER diagram (pgAdmin)
