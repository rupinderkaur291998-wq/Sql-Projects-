
USE sakila;

-- ============================================================
-- Question 1
-- Total rentals per film and quartile partitioning
-- ============================================================

/*
Question 1 Comment

In this query, I calculate the total number of rentals for each film in the Sakila
database and divide the films into four quartiles according to their rental counts.

How total rental count per film is calculated:
I joined film to inventory, then inventory to rental, because Sakila stores rentals
through inventory copies. COUNT(r.rental_id) counts the number of rental transactions
for each film. I used LEFT JOIN so the query can still keep a film in the output
even if there is no rental record for it.

Window function used for quartile partitioning:
I used NTILE(4) because it divides ordered rows into four groups. In this query,
it separates films into four rental quartiles.

ORDER BY logic:
The ORDER BY total_rentals DESC part places the most rented films first. Because
of this order, quartile 1 represents the strongest rental performers, while
quartile 4 contains the films with lower rental counts.
*/

WITH film_rental_counts AS (
    SELECT
        f.film_id,
        f.title AS film_title,
        COUNT(r.rental_id) AS total_rentals
    FROM film f
    LEFT JOIN inventory i
        ON f.film_id = i.film_id
    LEFT JOIN rental r
        ON i.inventory_id = r.inventory_id
    GROUP BY
        f.film_id,
        f.title
)
SELECT
    film_title,
    total_rentals,
    NTILE(4) OVER (ORDER BY total_rentals DESC) AS rental_quartile
FROM film_rental_counts
ORDER BY
    rental_quartile,
    total_rentals DESC,
    film_title;


-- ============================================================
-- Question 2
-- Films with rental rates above the category average
-- ============================================================

/*
Question 2 Comment

In this query, I identify the films whose rental rate is higher than the average
rental rate of their own film category.

What the inner query computes:
The inner query calculates the average rental rate for each category by joining
category, film_category, and film. AVG(f.rental_rate) is grouped by category_id
and category name.

How the outer query compares each film:
The outer query lists each film with its category and rental rate. It then joins
to the category average and compares the film rental rate with the category average
using f.rental_rate > category_avg.average_rental_rate.

How the comparison is performed per category:
The category average is grouped by category_id and joined back using category_id.
This ensures that each film is compared only with the average rental rate of its
own category.
*/

SELECT
    c.name AS category_name,
    f.title AS film_title,
    f.rental_rate,
    category_avg.average_rental_rate
FROM film f
INNER JOIN film_category fc
    ON f.film_id = fc.film_id
INNER JOIN category c
    ON fc.category_id = c.category_id
INNER JOIN (
    SELECT
        c.category_id,
        c.name AS category_name,
        AVG(f.rental_rate) AS average_rental_rate
    FROM category c
    INNER JOIN film_category fc
        ON c.category_id = fc.category_id
    INNER JOIN film f
        ON fc.film_id = f.film_id
    GROUP BY
        c.category_id,
        c.name
) AS category_avg
    ON c.category_id = category_avg.category_id
WHERE f.rental_rate > category_avg.average_rental_rate
ORDER BY
    c.name,
    f.rental_rate DESC,
    f.title;


-- ============================================================
-- Question 3
-- Rank films within each language by replacement cost
-- ============================================================

/*
Question 3 Comment

In this query, I rank films within each language group according to replacement
cost in descending order.

Ranking window function chosen:
I used DENSE_RANK() because it handles equal replacement costs clearly. Films
with the same replacement cost receive the same rank, and the next rank continues
without leaving gaps.

PARTITION BY logic:
PARTITION BY l.language_id, l.name creates a separate ranking group for each
language. This means the ranking restarts from 1 for every language in the database.

How ties are handled:
Because DENSE_RANK() is used, films with the same replacement cost within the same
language receive the same rank. The next different replacement cost receives the
next consecutive rank without gaps.
*/

SELECT
    f.title AS film_title,
    l.name AS language_name,
    f.replacement_cost,
    DENSE_RANK() OVER (
        PARTITION BY l.language_id, l.name
        ORDER BY f.replacement_cost DESC
    ) AS replacement_cost_rank
FROM film f
INNER JOIN language l
    ON f.language_id = l.language_id
ORDER BY
    l.name,
    replacement_cost_rank,
    f.title;


-- ============================================================
-- Question 4
-- Days between consecutive rentals for each customer
-- ============================================================

/*
Question 4 Comment

In this query, I calculate the number of days between each rental and the next
rental for the same customer.

Definition of consecutive rentals:
Consecutive rentals means the next rental made by the same customer after the
current rental. I ordered each customer's rentals by rental_date and rental_id
so the sequence is consistent.

Window function used:
LEAD(rental_date) is used to access the next rental date for the same customer.
The PARTITION BY customer_id clause ensures the next rental is found only within
the same customer's rental history.

How the date difference is computed:
DATEDIFF(next_rental_date, rental_date) calculates the interval in days between
the current rental date and the next rental date. If there is no next rental,
COALESCE returns 0.
*/

WITH customer_rental_sequence AS (
    SELECT
        rental_id,
        customer_id,
        rental_date,
        LEAD(rental_date) OVER (
            PARTITION BY customer_id
            ORDER BY rental_date, rental_id
        ) AS next_rental_date
    FROM rental
)
SELECT
    rental_id,
    customer_id,
    rental_date,
    COALESCE(DATEDIFF(next_rental_date, rental_date), 0) AS days_until_next_rental
FROM customer_rental_sequence
ORDER BY
    customer_id,
    rental_date,
    rental_id;


-- ============================================================
-- Question 5
-- Top ten film categories by total rental count
-- ============================================================

/*
Question 5 Comment

In this query, I find the top ten film categories by total number of rentals.

How total rentals per category are computed:
The query joins category, film_category, film, inventory, and rental tables.
Each rental is counted with COUNT(r.rental_id). Since rentals are connected to
films through inventory, these joins allow rentals to be summarized by category.

How the top ten is determined:
I sorted the categories from highest to lowest rental count using ORDER BY
total_rentals DESC. LIMIT 10 then keeps only the ten highest categories.

Why the selected grouping level matches the category requirement:
The data is grouped by category_id and category name, so each row in the result
represents one category. This matches the question because the required total is
at the category level.
*/

SELECT
    c.name AS category_name,
    COUNT(r.rental_id) AS total_rentals
FROM category c
INNER JOIN film_category fc
    ON c.category_id = fc.category_id
INNER JOIN film f
    ON fc.film_id = f.film_id
INNER JOIN inventory i
    ON f.film_id = i.film_id
INNER JOIN rental r
    ON i.inventory_id = r.inventory_id
GROUP BY
    c.category_id,
    c.name
ORDER BY
    total_rentals DESC,
    c.name
LIMIT 10;


-- ============================================================
-- Question 6
-- INSERT, UPDATE, DELETE, and verification on category table
-- ============================================================

/*
Question 6 Part A - INSERT Comment

This INSERT statement creates one new category record for the assignment.

Table affected:
The category table is affected.

Condition used to target the intended record:
The inserted category name is 'Our Best Data Analytics'. This assignment-specific
name is used to identify the record in later verification, update, and delete steps.

Why this is safe:
Only one new record is inserted. No existing Sakila records are modified.
*/

INSERT INTO category (name, last_update)
VALUES ('Our Best Data Analytics', NOW());


/*
Question 6 Part A - Verification SELECT Comment

This SELECT statement checks that the inserted category record exists.

Table affected:
No table is modified. The category table is only queried.

Condition used to target the intended record:
The WHERE condition searches for the exact inserted category name:
'Our Best Data Analytics'.

Why the verification confirms correctness:
If the SELECT query returns the inserted category record, it confirms that the
INSERT statement was successful.
*/

SELECT
    category_id,
    name,
    last_update
FROM category
WHERE name = 'Our Best Data Analytics';


/*
Question 6 Part B - UPDATE Comment

This UPDATE statement changes the category name of the record inserted in Part A.

Table affected:
The category table is affected.

Condition used to target the intended record:
The WHERE condition targets only the record with the original inserted name:
'Our Best Data Analytics'.

Why this is safe:
The condition targets the unique assignment-created record only, so existing
Sakila categories are not updated.
*/

SET SQL_SAFE_UPDATES = 0;

UPDATE category
SET
    name = 'Updated Data Analytics SQL',
    last_update = NOW()
WHERE name = 'Our Best Data Analytics';

SET SQL_SAFE_UPDATES = 1;


/*
Question 6 Part B - Verification SELECT Comment

This SELECT statement checks that the category name was updated correctly.

Table affected:
No table is modified. The category table is only queried.

Condition used to target the intended record:
The WHERE condition searches for the updated category name:
'Updated Data Analytics SQL'.

Why the verification confirms correctness:
If this SELECT query returns the updated record, it confirms that the UPDATE
statement was applied to the intended assignment-created record.
*/

SELECT
    category_id,
    name,
    last_update
FROM category
WHERE name = 'Updated Data Analytics SQL';


/*
Question 6 Part C - DELETE Comment

This DELETE statement removes the same category record created for the assignment.

Table affected:
The category table is affected.

Condition used to target the intended record:
The WHERE condition searches only for the updated assignment-created category name:
'Updated Data Analytics SQL'.

Why this is safe:
Only the newly created assignment record is deleted. No original Sakila category
records are deleted.
*/

SET SQL_SAFE_UPDATES = 0;

DELETE FROM category
WHERE name = 'Updated Data Analytics SQL';

SET SQL_SAFE_UPDATES = 1;


/*
Question 6 Part C - Verification SELECT Comment

This SELECT statement checks that the assignment-created category record has
been removed.

Table affected:
No table is modified. The category table is only queried.

Condition used to target the intended record:
The WHERE condition searches for the deleted category name:
'Updated Data Analytics SQL'.

Why the verification confirms correctness:
If this SELECT query returns no rows, it confirms that the DELETE statement
successfully removed the assignment-created record.
*/

SELECT
    category_id,
    name,
    last_update
FROM category
WHERE name = 'Updated Data Analytics SQL';


-- ============================================================
-- Question 7
-- Constructing an analytical dataset
-- ============================================================

/*
Question 7 Part A - CREATE TABLE Comment

This statement creates a new analytical table named film_rental_analysis.

Tables used:
This CREATE TABLE statement creates a new table and does not read from existing
Sakila tables.

How the dataset supports analytical tasks:
The table brings together film title, category, rental count, category average
rental rate, and quartile in one place. This makes the result easier to use for
analysis, reporting, charts, or dashboards.

How the attributes are derived:
film_title comes from the film table.
category_name comes from the category table.
total_rentals is calculated by counting rental records per film.
average_rental_rate is calculated as the average rental rate within each category.
rental_quartile is assigned using a window function based on total rentals.
*/

DROP TABLE IF EXISTS film_rental_analysis;

CREATE TABLE film_rental_analysis (
    film_title VARCHAR(255),
    category_name VARCHAR(25),
    total_rentals INT,
    average_rental_rate DECIMAL(5,2),
    rental_quartile INT
);


/*
Question 7 Part B - INSERT INTO Comment

This statement inserts analytical results into the film_rental_analysis table.

Tables used in the analytical query:
The query uses film, film_category, category, inventory, and rental from the Sakila
database. These tables connect films to categories and rentals.

How the dataset supports analytical tasks:
The inserted dataset summarizes film rental performance and category pricing
information in one table. This makes it suitable for further analysis, dashboard
creation, visualization, and comparison of films by category and rental popularity.

How the attributes are derived:
film_title is selected from film.title.
category_name is selected from category.name.
total_rentals is calculated with COUNT(r.rental_id) per film.
average_rental_rate is calculated with AVG(rental_rate) OVER (PARTITION BY category_id).
rental_quartile is calculated with NTILE(4) OVER (ORDER BY total_rentals DESC).
*/

INSERT INTO film_rental_analysis (
    film_title,
    category_name,
    total_rentals,
    average_rental_rate,
    rental_quartile
)
WITH film_category_rentals AS (
    SELECT
        f.film_id,
        f.title AS film_title,
        c.category_id,
        c.name AS category_name,
        f.rental_rate,
        COUNT(r.rental_id) AS total_rentals
    FROM film f
    INNER JOIN film_category fc
        ON f.film_id = fc.film_id
    INNER JOIN category c
        ON fc.category_id = c.category_id
    LEFT JOIN inventory i
        ON f.film_id = i.film_id
    LEFT JOIN rental r
        ON i.inventory_id = r.inventory_id
    GROUP BY
        f.film_id,
        f.title,
        c.category_id,
        c.name,
        f.rental_rate
),
film_category_analytics AS (
    SELECT
        film_title,
        category_name,
        total_rentals,
        AVG(rental_rate) OVER (PARTITION BY category_id) AS average_rental_rate,
        NTILE(4) OVER (ORDER BY total_rentals DESC) AS rental_quartile
    FROM film_category_rentals
)
SELECT
    film_title,
    category_name,
    total_rentals,
    ROUND(average_rental_rate, 2) AS average_rental_rate,
    rental_quartile
FROM film_category_analytics;


/*
Question 7 Part C - Verification SELECT Comment

This SELECT statement displays the contents of the new film_rental_analysis table.

Tables used:
The query reads from the film_rental_analysis table created and populated in
Parts A and B.

How the dataset supports analytical tasks:
The output confirms that the table contains meaningful analytical values, including
film titles, categories, rental totals, category average rental rates, and rental
quartiles. These fields can be used for reports, charts, dashboards, and further
statistical analysis.

How the verification confirms correctness:
If rows are returned with populated values for all required attributes, it confirms
that the analytical table was successfully created and populated.
*/

SELECT
    film_title,
    category_name,
    total_rentals,
    average_rental_rate,
    rental_quartile
FROM film_rental_analysis
ORDER BY
    rental_quartile,
    total_rentals DESC,
    category_name,
    film_title;
