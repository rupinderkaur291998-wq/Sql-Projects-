-- =========================================================
-- Question 2: SQL Queries using the World Database
-- =========================================================
-- In this section, we are using the world database to write 
-- SQL queries that retrieve specific information based on 
-- the given requirements.

USE world;

-- ---------------------------------------------------------
-- Query A: Retrieve all countries
-- ---------------------------------------------------------
-- In this query, we are selecting all the columns from the 
-- country table. This helps us view the complete list of 
-- countries available in the database without applying any filter.

SELECT * 
FROM country;


-- ---------------------------------------------------------
-- Query B: Retrieve countries located in Europe
-- ---------------------------------------------------------
-- This query filters the country table to display only those 
-- countries that belong to the continent of Europe. We have 
-- selected only the Name column to keep the output clear.

SELECT Name FROM country
WHERE Continent = 'Europe';


-- ---------------------------------------------------------
-- Query C: Countries where English is spoken by 70% or more
-- ---------------------------------------------------------
-- Here, we are identifying countries where English is widely spoken. 
-- The condition checks for the English language and ensures that 
-- the percentage is 70 or higher. We have also used the ROUND 
-- function to present the percentage values neatly.

SELECT CountryCode, ROUND(Percentage,2) AS English_Percentage
FROM countrylanguage
WHERE Language = 'English'
AND Percentage >= 70;


-- ---------------------------------------------------------
-- Query D: Countries independent in the 18th century
-- ---------------------------------------------------------
-- This query retrieves countries that gained independence 
-- between 1700 and 1799. Additionally, we used a simple 
-- arithmetic expression to show how many years after 1700 
-- each country became independent.

SELECT Name, IndepYear, (IndepYear - 1700) AS Years_After_1700
FROM country WHERE IndepYear BETWEEN 1700 AND 1799;



-- ---------------------------------------------------------
-- Query E: Cities from Punjab and Delhi in India
-- ---------------------------------------------------------
-- In this query, we are selecting cities from India that are 
-- located in the Punjab and Delhi districts. The IN clause 
-- is used to filter multiple district values efficiently.

SELECT Name, CountryCode, District
FROM city
WHERE CountryCode = 'IND'
AND District IN ('Punjab', 'Delhi');

-- Hope you loved the way we performed
-- Thank you from all team members