CREATE DATABASE food_delivery_analytics;
USE food_delivery_analytics;

-- =========================================================
-- CPSC500 FINAL PROJECT – GROUP 04
-- Intelligent Food Delivery Management and Analytics System
-- =========================================================

CREATE DATABASE IF NOT EXISTS food_delivery_analytics;

USE food_delivery_analytics;

-- =========================================================
-- 1. CUSTOMERS
-- Stores customer account information and JSON preferences
-- =========================================================

CREATE TABLE customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    date_of_birth DATE,
    registration_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    customer_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    preferences_json JSON,

    CONSTRAINT chk_customer_status
    CHECK (customer_status IN ('Active', 'Inactive', 'Suspended'))
);

-- =========================================================
-- 2. CUSTOMER ADDRESSES
-- One customer can have multiple delivery addresses
-- =========================================================

CREATE TABLE customer_addresses (
    address_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    address_type VARCHAR(20) NOT NULL,
    street_address VARCHAR(150) NOT NULL,
    city VARCHAR(60) NOT NULL,
    province VARCHAR(50) NOT NULL,
    postal_code VARCHAR(10) NOT NULL,
    delivery_instructions VARCHAR(255),
    is_default BOOLEAN DEFAULT FALSE,

    CONSTRAINT chk_address_type
    CHECK (address_type IN ('Home', 'Work', 'Other')),

    CONSTRAINT fk_address_customer
    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE
);

-- =========================================================
-- 3. RESTAURANTS
-- Stores restaurant information
-- =========================================================

CREATE TABLE restaurants (
    restaurant_id INT AUTO_INCREMENT PRIMARY KEY,
    restaurant_name VARCHAR(100) NOT NULL,
    cuisine_type VARCHAR(60) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20) UNIQUE,
    street_address VARCHAR(150) NOT NULL,
    city VARCHAR(60) NOT NULL,
    opening_time TIME NOT NULL,
    closing_time TIME NOT NULL,
    restaurant_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_restaurant_status
    CHECK (restaurant_status IN ('Active', 'Inactive', 'Suspended'))
);

-- =========================================================
-- 4. RESTAURANT COMPLIANCE
-- Stores XML compliance information in a TEXT field
-- One-to-one relationship with restaurants
-- =========================================================

CREATE TABLE restaurant_compliance (
    compliance_id INT AUTO_INCREMENT PRIMARY KEY,
    restaurant_id INT NOT NULL UNIQUE,
    compliance_xml TEXT NOT NULL,
    last_updated DATETIME DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_compliance_restaurant
    FOREIGN KEY (restaurant_id)
    REFERENCES restaurants(restaurant_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE
);

-- =========================================================
-- 5. MENU CATEGORIES
-- Stores categories belonging to restaurants
-- =========================================================

CREATE TABLE menu_categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    restaurant_id INT NOT NULL,
    category_name VARCHAR(60) NOT NULL,
    category_description VARCHAR(255),

    CONSTRAINT uq_restaurant_category
    UNIQUE (restaurant_id, category_name),

    CONSTRAINT fk_category_restaurant
    FOREIGN KEY (restaurant_id)
    REFERENCES restaurants(restaurant_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE
);

-- =========================================================
-- 6. MENU ITEMS
-- Stores food and beverage products
-- =========================================================

CREATE TABLE menu_items (
    menu_item_id INT AUTO_INCREMENT PRIMARY KEY,
    category_id INT NOT NULL,
    item_name VARCHAR(100) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    is_vegetarian BOOLEAN DEFAULT FALSE,
    is_available BOOLEAN DEFAULT TRUE,
    preparation_minutes INT NOT NULL,

    CONSTRAINT chk_menu_price
    CHECK (price > 0),

    CONSTRAINT chk_preparation_minutes
    CHECK (preparation_minutes > 0),

    CONSTRAINT uq_category_item
    UNIQUE (category_id, item_name),

    CONSTRAINT fk_menu_item_category
    FOREIGN KEY (category_id)
    REFERENCES menu_categories(category_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE
);

-- =========================================================
-- 7. DRIVERS
-- Stores delivery driver information
-- =========================================================

CREATE TABLE drivers (
    driver_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL UNIQUE,
    license_number VARCHAR(50) NOT NULL UNIQUE,
    vehicle_type VARCHAR(30) NOT NULL,
    hire_date DATE NOT NULL,
    driver_status VARCHAR(20) NOT NULL DEFAULT 'Available',
    average_rating DECIMAL(3,2) DEFAULT 0.00,

    CONSTRAINT chk_vehicle_type
    CHECK (vehicle_type IN ('Car', 'Bicycle', 'Scooter')),

    CONSTRAINT chk_driver_status
    CHECK (driver_status IN ('Available', 'Busy', 'Inactive')),

    CONSTRAINT chk_driver_rating
    CHECK (average_rating BETWEEN 0 AND 5)
);

-- =========================================================
-- 8. ORDERS
-- Stores customer food orders
-- =========================================================

CREATE TABLE orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    address_id INT NOT NULL,
    order_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    order_status VARCHAR(30) NOT NULL DEFAULT 'Pending',
    subtotal DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    delivery_fee DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    tax_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    discount_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    special_instructions VARCHAR(255),

    CONSTRAINT chk_order_status
    CHECK (
        order_status IN (
            'Pending',
            'Confirmed',
            'Preparing',
            'Ready',
            'Out for Delivery',
            'Delivered',
            'Cancelled'
        )
    ),

    CONSTRAINT chk_order_amounts
    CHECK (
        subtotal >= 0
        AND delivery_fee >= 0
        AND tax_amount >= 0
        AND discount_amount >= 0
        AND total_amount >= 0
    ),

    CONSTRAINT fk_order_customer
    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT,

    CONSTRAINT fk_order_restaurant
    FOREIGN KEY (restaurant_id)
    REFERENCES restaurants(restaurant_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT,

    CONSTRAINT fk_order_address
    FOREIGN KEY (address_id)
    REFERENCES customer_addresses(address_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT
);

-- =========================================================
-- 9. ORDER ITEMS
-- Junction table between orders and menu items
-- =========================================================

CREATE TABLE order_items (
    order_item_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    menu_item_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    item_total DECIMAL(10,2)
        GENERATED ALWAYS AS (quantity * unit_price) STORED,

    CONSTRAINT chk_order_item_quantity
    CHECK (quantity > 0),

    CONSTRAINT chk_order_item_price
    CHECK (unit_price > 0),

    CONSTRAINT uq_order_menu_item
    UNIQUE (order_id, menu_item_id),

    CONSTRAINT fk_order_item_order
    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE,

    CONSTRAINT fk_order_item_menu
    FOREIGN KEY (menu_item_id)
    REFERENCES menu_items(menu_item_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT
);

-- =========================================================
-- 10. PAYMENTS
-- One order can have multiple payment attempts
-- =========================================================

CREATE TABLE payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    payment_status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    payment_amount DECIMAL(10,2) NOT NULL,
    transaction_reference VARCHAR(100) UNIQUE,
    payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_payment_method
    CHECK (
        payment_method IN (
            'Credit Card',
            'Debit Card',
            'Digital Wallet',
            'Cash'
        )
    ),

    CONSTRAINT chk_payment_status
    CHECK (
        payment_status IN (
            'Pending',
            'Completed',
            'Failed',
            'Refunded'
        )
    ),

    CONSTRAINT chk_payment_amount
    CHECK (payment_amount >= 0),

    CONSTRAINT fk_payment_order
    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE
);

-- =========================================================
-- 11. DELIVERIES
-- One-to-one relationship with orders
-- =========================================================

CREATE TABLE deliveries (
    delivery_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    driver_id INT NOT NULL,
    assigned_at DATETIME,
    pickup_time DATETIME,
    delivered_time DATETIME,
    estimated_minutes INT NOT NULL,
    actual_minutes INT,
    delivery_distance_km DECIMAL(6,2),
    delivery_status VARCHAR(30) NOT NULL DEFAULT 'Assigned',

    CONSTRAINT chk_estimated_minutes
    CHECK (estimated_minutes > 0),

    CONSTRAINT chk_actual_minutes
    CHECK (actual_minutes IS NULL OR actual_minutes >= 0),

    CONSTRAINT chk_delivery_distance
    CHECK (
        delivery_distance_km IS NULL
        OR delivery_distance_km >= 0
    ),

    CONSTRAINT chk_delivery_status
    CHECK (
        delivery_status IN (
            'Assigned',
            'Picked Up',
            'Delivered',
            'Failed'
        )
    ),

    CONSTRAINT fk_delivery_order
    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE,

    CONSTRAINT fk_delivery_driver
    FOREIGN KEY (driver_id)
    REFERENCES drivers(driver_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT
);

-- =========================================================
-- 12. PROMOTIONS
-- Stores promotional offers and discounts
-- =========================================================

CREATE TABLE promotions (
    promotion_id INT AUTO_INCREMENT PRIMARY KEY,
    promotion_code VARCHAR(30) NOT NULL UNIQUE,
    promotion_name VARCHAR(100) NOT NULL,
    discount_type VARCHAR(20) NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    minimum_order_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    is_active BOOLEAN DEFAULT TRUE,

    CONSTRAINT chk_discount_type
    CHECK (discount_type IN ('Percentage', 'Fixed')),

    CONSTRAINT chk_discount_value
    CHECK (discount_value > 0),

    CONSTRAINT chk_promotion_dates
    CHECK (end_date >= start_date),

    CONSTRAINT chk_minimum_order
    CHECK (minimum_order_amount >= 0)
);

-- =========================================================
-- 13. ORDER PROMOTIONS
-- Junction table between orders and promotions
-- =========================================================

CREATE TABLE order_promotions (
    order_id INT NOT NULL,
    promotion_id INT NOT NULL,
    discount_applied DECIMAL(10,2) NOT NULL DEFAULT 0.00,

    PRIMARY KEY (order_id, promotion_id),

    CONSTRAINT chk_discount_applied
    CHECK (discount_applied >= 0),

    CONSTRAINT fk_order_promotion_order
    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE,

    CONSTRAINT fk_order_promotion_promotion
    FOREIGN KEY (promotion_id)
    REFERENCES promotions(promotion_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT
);

-- =========================================================
-- 14. CUSTOMER REVIEWS
-- One completed order can receive one review
-- =========================================================

CREATE TABLE customer_reviews (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    customer_id INT NOT NULL,
    restaurant_rating INT NOT NULL,
    driver_rating INT NOT NULL,
    review_text TEXT,
    review_date DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_restaurant_rating
    CHECK (restaurant_rating BETWEEN 1 AND 5),

    CONSTRAINT chk_review_driver_rating
    CHECK (driver_rating BETWEEN 1 AND 5),

    CONSTRAINT fk_review_order
    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE,

    CONSTRAINT fk_review_customer
    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id)
    ON UPDATE CASCADE
    ON DELETE RESTRICT
);

-- =========================================================
-- 15. AUDIT LOGS
-- Stores automatic records created by triggers
-- =========================================================

CREATE TABLE audit_logs (
    log_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    table_name VARCHAR(60) NOT NULL,
    record_id INT NOT NULL,
    action_type VARCHAR(20) NOT NULL,
    old_values JSON,
    new_values JSON,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    changed_by VARCHAR(100),

    CONSTRAINT chk_audit_action
    CHECK (action_type IN ('INSERT', 'UPDATE', 'DELETE'))
);

-- =========================================================
-- VALIDATION QUERY
-- Confirms that all 15 tables were created
-- =========================================================

USE food_delivery_analytics;
SHOW TABLES;

USE food_delivery_analytics;

-- =========================================================
-- INDEXES
-- These indexes improve the performance of common searches,
-- joins, filters, and reporting queries.
-- =========================================================

-- Supports customer order-history queries ordered by date
CREATE INDEX idx_orders_customer_date
ON orders(customer_id, order_date);

-- Supports restaurant performance and order-status reports
CREATE INDEX idx_orders_restaurant_status
ON orders(restaurant_id, order_status);

-- Supports searches for deliveries assigned to drivers
CREATE INDEX idx_deliveries_driver_status
ON deliveries(driver_id, delivery_status);

-- Supports payment-history and payment-status queries
CREATE INDEX idx_payments_order_status
ON payments(order_id, payment_status);

-- Supports menu-item searches by category and availability
CREATE INDEX idx_menu_items_category_available
ON menu_items(category_id, is_available);

-- Full-text index supports keyword searches in menu descriptions
CREATE FULLTEXT INDEX idx_menu_item_fulltext
ON menu_items(item_name, description);


-- =========================================================
-- VIEW 1: RESTAURANT PERFORMANCE
-- Purpose:
-- Summarizes restaurant orders, revenue, and customer ratings.
-- This view supports management reporting and performance analysis.
-- =========================================================

CREATE OR REPLACE VIEW vw_restaurant_performance AS
SELECT
    r.restaurant_id,
    r.restaurant_name,
    r.cuisine_type,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COALESCE(SUM(o.total_amount), 0) AS total_revenue,
    ROUND(AVG(cr.restaurant_rating), 2) AS average_rating
FROM restaurants r
LEFT JOIN orders o
    ON r.restaurant_id = o.restaurant_id
LEFT JOIN customer_reviews cr
    ON o.order_id = cr.order_id
GROUP BY
    r.restaurant_id,
    r.restaurant_name,
    r.cuisine_type;


-- =========================================================
-- VIEW 2: CUSTOMER ORDER SUMMARY
-- Purpose:
-- Summarizes each customer's order activity and lifetime value.
-- This view supports customer-behaviour analysis and segmentation.
-- =========================================================

CREATE OR REPLACE VIEW vw_customer_order_summary AS
SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.email,
    COUNT(o.order_id) AS total_orders,
    COALESCE(SUM(o.total_amount), 0) AS lifetime_value,
    ROUND(AVG(o.total_amount), 2) AS average_order_value,
    MAX(o.order_date) AS latest_order_date
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email;


-- =========================================================
-- VALIDATION
-- Confirms that both views were created successfully
-- =========================================================

SHOW FULL TABLES
WHERE Table_type = 'VIEW';

SELECT * FROM vw_restaurant_performance;

SELECT * FROM vw_customer_order_summary;

USE food_delivery_analytics;

-- =========================================================
-- DATA POPULATION – BATCH 1
-- Customers, addresses, restaurants, compliance records,
-- menu categories, menu items, drivers, and promotions
-- =========================================================

-- ---------------------------------------------------------
-- 1. CUSTOMERS: 10 records
-- ---------------------------------------------------------

INSERT INTO customers
(first_name, last_name, email, phone, password_hash, date_of_birth,
 customer_status, preferences_json)
VALUES
('Aman', 'Singh', 'aman.singh@email.com', '6475551001', 'hash_aman_001',
 '1992-03-14', 'Active',
 JSON_OBJECT(
     'diet', 'Vegetarian',
     'allergies', JSON_ARRAY('Peanuts'),
     'preferred_cuisines', JSON_ARRAY('Indian', 'Italian'),
     'notification_method', 'SMS'
 )),

('Emily', 'Wilson', 'emily.wilson@email.com', '6475551002', 'hash_emily_002',
 '1988-07-21', 'Active',
 JSON_OBJECT(
     'diet', 'Non-Vegetarian',
     'allergies', JSON_ARRAY(),
     'preferred_cuisines', JSON_ARRAY('Canadian', 'Mexican'),
     'notification_method', 'Email'
 )),

('Noah', 'Brown', 'noah.brown@email.com', '6475551003', 'hash_noah_003',
 '1995-11-02', 'Active',
 JSON_OBJECT(
     'diet', 'Vegan',
     'allergies', JSON_ARRAY('Dairy'),
     'preferred_cuisines', JSON_ARRAY('Thai', 'Mediterranean'),
     'notification_method', 'Push'
 )),

('Simran', 'Kaur', 'simran.kaur@email.com', '6475551004', 'hash_simran_004',
 '1991-05-18', 'Active',
 JSON_OBJECT(
     'diet', 'Vegetarian',
     'allergies', JSON_ARRAY(),
     'preferred_cuisines', JSON_ARRAY('Indian', 'Chinese'),
     'notification_method', 'SMS'
 )),

('Liam', 'Martin', 'liam.martin@email.com', '6475551005', 'hash_liam_005',
 '1986-12-09', 'Active',
 JSON_OBJECT(
     'diet', 'Non-Vegetarian',
     'allergies', JSON_ARRAY('Shellfish'),
     'preferred_cuisines', JSON_ARRAY('Italian', 'Canadian'),
     'notification_method', 'Email'
 )),

('Olivia', 'Taylor', 'olivia.taylor@email.com', '6475551006', 'hash_olivia_006',
 '1997-01-25', 'Active',
 JSON_OBJECT(
     'diet', 'Vegetarian',
     'allergies', JSON_ARRAY('Gluten'),
     'preferred_cuisines', JSON_ARRAY('Mexican', 'Mediterranean'),
     'notification_method', 'Push'
 )),

('Harpreet', 'Gill', 'harpreet.gill@email.com', '6475551007', 'hash_harpreet_007',
 '1989-09-30', 'Active',
 JSON_OBJECT(
     'diet', 'Non-Vegetarian',
     'allergies', JSON_ARRAY(),
     'preferred_cuisines', JSON_ARRAY('Indian', 'Thai'),
     'notification_method', 'SMS'
 )),

('Sophia', 'Anderson', 'sophia.anderson@email.com', '6475551008', 'hash_sophia_008',
 '1994-06-12', 'Active',
 JSON_OBJECT(
     'diet', 'Vegan',
     'allergies', JSON_ARRAY('Nuts'),
     'preferred_cuisines', JSON_ARRAY('Mediterranean', 'Italian'),
     'notification_method', 'Email'
 )),

('Ethan', 'Clark', 'ethan.clark@email.com', '6475551009', 'hash_ethan_009',
 '1990-04-07', 'Inactive',
 JSON_OBJECT(
     'diet', 'Non-Vegetarian',
     'allergies', JSON_ARRAY(),
     'preferred_cuisines', JSON_ARRAY('Chinese', 'Mexican'),
     'notification_method', 'Push'
 )),

('Mehak', 'Sharma', 'mehak.sharma@email.com', '6475551010', 'hash_mehak_010',
 '1998-08-16', 'Active',
 JSON_OBJECT(
     'diet', 'Vegetarian',
     'allergies', JSON_ARRAY('Eggs'),
     'preferred_cuisines', JSON_ARRAY('Indian', 'Canadian'),
     'notification_method', 'SMS'
 ));


-- ---------------------------------------------------------
-- 2. CUSTOMER ADDRESSES: 15 records
-- ---------------------------------------------------------

INSERT INTO customer_addresses
(customer_id, address_type, street_address, city, province, postal_code,
 delivery_instructions, is_default)
VALUES
(1, 'Home', '15 King Street West', 'Cambridge', 'Ontario', 'N1R 3B2',
 'Leave at front door', TRUE),

(1, 'Work', '120 Hespeler Road', 'Cambridge', 'Ontario', 'N1R 6V6',
 'Call upon arrival', FALSE),

(2, 'Home', '48 Cedar Street', 'Kitchener', 'Ontario', 'N2H 5P8',
 'Unit 204', TRUE),

(3, 'Home', '92 Queen Street', 'Cambridge', 'Ontario', 'N3C 1G2',
 'Use side entrance', TRUE),

(3, 'Work', '300 Pinebush Road', 'Cambridge', 'Ontario', 'N1T 1Z6',
 'Reception desk delivery', FALSE),

(4, 'Home', '63 Foxmeadow Road', 'Cambridge', 'Ontario', 'N1T 2A1',
 'Ring the doorbell', TRUE),

(5, 'Home', '101 Weber Street', 'Waterloo', 'Ontario', 'N2J 3G7',
 'Apartment 507', TRUE),

(5, 'Other', '22 University Avenue', 'Waterloo', 'Ontario', 'N2L 3G1',
 'Meet in lobby', FALSE),

(6, 'Home', '77 Victoria Street', 'Kitchener', 'Ontario', 'N2G 2A4',
 NULL, TRUE),

(7, 'Home', '24 Maple Grove Road', 'Cambridge', 'Ontario', 'N3H 4R7',
 'Do not knock; sleeping baby', TRUE),

(7, 'Work', '180 Sheldon Drive', 'Cambridge', 'Ontario', 'N1R 7K9',
 'Deliver to warehouse office', FALSE),

(8, 'Home', '36 Highland Road', 'Kitchener', 'Ontario', 'N2M 3C8',
 'Buzz 809', TRUE),

(9, 'Home', '55 Albert Street', 'Waterloo', 'Ontario', 'N2L 3S2',
 NULL, TRUE),

(10, 'Home', '88 Franklin Boulevard', 'Cambridge', 'Ontario', 'N1R 8B5',
 'Leave with concierge', TRUE),

(10, 'Work', '210 Holiday Inn Drive', 'Cambridge', 'Ontario', 'N3C 1Z4',
 'Call five minutes before arrival', FALSE);


-- ---------------------------------------------------------
-- 3. RESTAURANTS: 6 records
-- ---------------------------------------------------------

INSERT INTO restaurants
(restaurant_name, cuisine_type, email, phone, street_address, city,
 opening_time, closing_time, restaurant_status)
VALUES
('Punjab Spice House', 'Indian', 'contact@punjabspice.ca', '5195552001',
 '45 Main Street', 'Cambridge', '11:00:00', '22:00:00', 'Active'),

('Bella Italia Kitchen', 'Italian', 'info@bellaitalia.ca', '5195552002',
 '82 King Street East', 'Kitchener', '11:30:00', '21:30:00', 'Active'),

('Golden Dragon Bistro', 'Chinese', 'service@goldendragon.ca', '5195552003',
 '150 Hespeler Road', 'Cambridge', '10:30:00', '22:30:00', 'Active'),

('Fresh Mediterranean Grill', 'Mediterranean', 'hello@freshmed.ca', '5195552004',
 '60 University Avenue', 'Waterloo', '10:00:00', '21:00:00', 'Active'),

('Maple Burger Company', 'Canadian', 'orders@mapleburger.ca', '5195552005',
 '205 Fairway Road', 'Kitchener', '11:00:00', '23:00:00', 'Active'),

('Casa Fiesta', 'Mexican', 'support@casafiesta.ca', '5195552006',
 '98 Water Street', 'Cambridge', '12:00:00', '22:00:00', 'Active');


-- ---------------------------------------------------------
-- 4. RESTAURANT COMPLIANCE: 6 XML records
-- ---------------------------------------------------------

INSERT INTO restaurant_compliance
(restaurant_id, compliance_xml)
VALUES
(1,
 '<compliance>
    <licenseNumber>ON-RST-1001</licenseNumber>
    <inspectionStatus>Passed</inspectionStatus>
    <inspectionDate>2026-02-15</inspectionDate>
    <expiryDate>2027-02-15</expiryDate>
  </compliance>'),

(2,
 '<compliance>
    <licenseNumber>ON-RST-1002</licenseNumber>
    <inspectionStatus>Passed</inspectionStatus>
    <inspectionDate>2026-01-20</inspectionDate>
    <expiryDate>2027-01-20</expiryDate>
  </compliance>'),

(3,
 '<compliance>
    <licenseNumber>ON-RST-1003</licenseNumber>
    <inspectionStatus>Conditional</inspectionStatus>
    <inspectionDate>2026-03-08</inspectionDate>
    <expiryDate>2026-09-08</expiryDate>
  </compliance>'),

(4,
 '<compliance>
    <licenseNumber>ON-RST-1004</licenseNumber>
    <inspectionStatus>Passed</inspectionStatus>
    <inspectionDate>2026-02-27</inspectionDate>
    <expiryDate>2027-02-27</expiryDate>
  </compliance>'),

(5,
 '<compliance>
    <licenseNumber>ON-RST-1005</licenseNumber>
    <inspectionStatus>Passed</inspectionStatus>
    <inspectionDate>2026-04-11</inspectionDate>
    <expiryDate>2027-04-11</expiryDate>
  </compliance>'),

(6,
 '<compliance>
    <licenseNumber>ON-RST-1006</licenseNumber>
    <inspectionStatus>Passed</inspectionStatus>
    <inspectionDate>2026-05-04</inspectionDate>
    <expiryDate>2027-05-04</expiryDate>
  </compliance>');


-- ---------------------------------------------------------
-- 5. MENU CATEGORIES: 12 records
-- Two categories for each restaurant
-- ---------------------------------------------------------

INSERT INTO menu_categories
(restaurant_id, category_name, category_description)
VALUES
(1, 'Indian Main Courses', 'Traditional Indian curries and rice dishes'),
(1, 'Indian Appetizers', 'Popular Indian starters and snacks'),

(2, 'Italian Main Courses', 'Pasta, pizza, and Italian entrées'),
(2, 'Italian Desserts', 'Traditional Italian desserts'),

(3, 'Chinese Main Courses', 'Noodles, rice, and stir-fried dishes'),
(3, 'Chinese Appetizers', 'Chinese starters and small plates'),

(4, 'Mediterranean Meals', 'Fresh Mediterranean bowls and platters'),
(4, 'Mediterranean Sides', 'Salads, dips, and side dishes'),

(5, 'Burgers', 'Beef, chicken, and vegetarian burgers'),
(5, 'Sides and Drinks', 'Fries, onion rings, and beverages'),

(6, 'Mexican Main Courses', 'Tacos, burritos, and quesadillas'),
(6, 'Mexican Sides', 'Nachos, salsa, and side dishes');


-- ---------------------------------------------------------
-- 6. MENU ITEMS: 30 records
-- ---------------------------------------------------------

INSERT INTO menu_items
(category_id, item_name, description, price, is_vegetarian,
 is_available, preparation_minutes)
VALUES
(1, 'Butter Chicken', 'Creamy tomato-based chicken curry', 17.99, FALSE, TRUE, 25),
(1, 'Paneer Tikka Masala', 'Paneer cooked in a rich masala sauce', 16.49, TRUE, TRUE, 22),
(1, 'Dal Makhani', 'Slow-cooked black lentils with spices', 13.99, TRUE, TRUE, 20),

(2, 'Vegetable Samosa', 'Crispy pastry filled with spiced vegetables', 6.99, TRUE, TRUE, 12),
(2, 'Chicken Tikka', 'Marinated chicken cooked in a clay oven', 11.99, FALSE, TRUE, 18),

(3, 'Margherita Pizza', 'Pizza with tomato, mozzarella, and basil', 15.99, TRUE, TRUE, 20),
(3, 'Chicken Alfredo Pasta', 'Creamy Alfredo pasta with grilled chicken', 18.49, FALSE, TRUE, 24),
(3, 'Vegetable Lasagna', 'Layered pasta with vegetables and cheese', 17.25, TRUE, TRUE, 28),

(4, 'Tiramisu', 'Coffee-flavoured Italian dessert', 8.49, TRUE, TRUE, 8),
(4, 'Chocolate Panna Cotta', 'Creamy chocolate dessert', 7.99, TRUE, TRUE, 8),

(5, 'Chicken Fried Rice', 'Fried rice with chicken and vegetables', 14.99, FALSE, TRUE, 18),
(5, 'Vegetable Chow Mein', 'Noodles stir-fried with fresh vegetables', 13.49, TRUE, TRUE, 17),
(5, 'Beef and Broccoli', 'Beef and broccoli in savoury sauce', 16.99, FALSE, TRUE, 21),

(6, 'Vegetable Spring Rolls', 'Crispy rolls with mixed vegetables', 6.49, TRUE, TRUE, 10),
(6, 'Chicken Dumplings', 'Steamed dumplings filled with chicken', 9.49, FALSE, TRUE, 14),

(7, 'Chicken Shawarma Bowl', 'Chicken, rice, vegetables, and garlic sauce', 16.99, FALSE, TRUE, 18),
(7, 'Falafel Platter', 'Falafel, hummus, salad, and pita bread', 15.49, TRUE, TRUE, 16),
(7, 'Lamb Gyro Plate', 'Seasoned lamb with rice and Greek salad', 18.99, FALSE, TRUE, 22),

(8, 'Greek Salad', 'Tomatoes, cucumber, olives, and feta cheese', 10.49, TRUE, TRUE, 8),
(8, 'Hummus and Pita', 'Creamy hummus served with warm pita', 7.49, TRUE, TRUE, 7),

(9, 'Classic Beef Burger', 'Beef patty with lettuce, tomato, and cheese', 14.99, FALSE, TRUE, 16),
(9, 'Crispy Chicken Burger', 'Breaded chicken with spicy mayonnaise', 15.49, FALSE, TRUE, 17),
(9, 'Plant-Based Burger', 'Plant-based patty with fresh vegetables', 16.49, TRUE, TRUE, 15),

(10, 'French Fries', 'Golden crispy potato fries', 5.49, TRUE, TRUE, 9),
(10, 'Onion Rings', 'Crispy battered onion rings', 6.49, TRUE, TRUE, 10),

(11, 'Chicken Tacos', 'Three tacos with seasoned chicken', 14.49, FALSE, TRUE, 15),
(11, 'Vegetable Burrito', 'Rice, beans, vegetables, and salsa', 13.99, TRUE, TRUE, 17),
(11, 'Beef Quesadilla', 'Grilled tortilla with beef and cheese', 15.99, FALSE, TRUE, 18),

(12, 'Loaded Nachos', 'Nachos with cheese, beans, salsa, and jalapeños', 11.99, TRUE, TRUE, 12),
(12, 'Guacamole and Chips', 'Fresh guacamole served with tortilla chips', 8.49, TRUE, TRUE, 8);


-- ---------------------------------------------------------
-- 7. DRIVERS: 8 records
-- ---------------------------------------------------------

INSERT INTO drivers
(first_name, last_name, email, phone, license_number, vehicle_type,
 hire_date, driver_status, average_rating)
VALUES
('Daniel', 'Lee', 'daniel.lee@delivery.ca', '5195553001',
 'D10001ON', 'Car', '2024-01-15', 'Available', 4.70),

('Gurpreet', 'Sandhu', 'gurpreet.sandhu@delivery.ca', '5195553002',
 'D10002ON', 'Car', '2024-03-10', 'Available', 4.85),

('Michael', 'Johnson', 'michael.johnson@delivery.ca', '5195553003',
 'D10003ON', 'Scooter', '2024-06-22', 'Busy', 4.55),

('Priya', 'Patel', 'priya.patel@delivery.ca', '5195553004',
 'D10004ON', 'Car', '2025-01-08', 'Available', 4.90),

('James', 'Walker', 'james.walker@delivery.ca', '5195553005',
 'D10005ON', 'Bicycle', '2025-02-17', 'Available', 4.30),

('Navdeep', 'Brar', 'navdeep.brar@delivery.ca', '5195553006',
 'D10006ON', 'Car', '2025-04-12', 'Busy', 4.75),

('Rachel', 'Thomas', 'rachel.thomas@delivery.ca', '5195553007',
 'D10007ON', 'Scooter', '2025-07-01', 'Available', 4.60),

('Kevin', 'White', 'kevin.white@delivery.ca', '5195553008',
 'D10008ON', 'Car', '2025-09-19', 'Inactive', 4.20);


-- ---------------------------------------------------------
-- 8. PROMOTIONS: 6 records
-- ---------------------------------------------------------

INSERT INTO promotions
(promotion_code, promotion_name, discount_type, discount_value,
 start_date, end_date, minimum_order_amount, is_active)
VALUES
('WELCOME10', 'New Customer Discount', 'Percentage', 10.00,
 '2026-01-01', '2026-12-31', 20.00, TRUE),

('SAVE5', 'Five Dollar Savings', 'Fixed', 5.00,
 '2026-02-01', '2026-08-31', 30.00, TRUE),

('WEEKEND15', 'Weekend Special', 'Percentage', 15.00,
 '2026-03-01', '2026-09-30', 35.00, TRUE),

('FREEDAY7', 'Seven Dollar Discount', 'Fixed', 7.00,
 '2026-04-01', '2026-07-31', 40.00, TRUE),

('SUMMER20', 'Summer Promotion', 'Percentage', 20.00,
 '2026-06-01', '2026-08-31', 50.00, TRUE),

('OLDPROMO', 'Expired Promotion', 'Fixed', 4.00,
 '2025-01-01', '2025-12-31', 25.00, FALSE);


-- =========================================================
-- VALIDATION QUERIES
-- These queries confirm that Batch 1 was inserted correctly.
-- =========================================================

SELECT COUNT(*) AS customer_count
FROM customers;

SELECT COUNT(*) AS address_count
FROM customer_addresses;

SELECT COUNT(*) AS restaurant_count
FROM restaurants;

SELECT COUNT(*) AS compliance_count
FROM restaurant_compliance;

SELECT COUNT(*) AS category_count
FROM menu_categories;

SELECT COUNT(*) AS menu_item_count
FROM menu_items;

SELECT COUNT(*) AS driver_count
FROM drivers;

SELECT COUNT(*) AS promotion_count
FROM promotions;

-- Total Batch 1 records should equal 93
SELECT
    (SELECT COUNT(*) FROM customers) +
    (SELECT COUNT(*) FROM customer_addresses) +
    (SELECT COUNT(*) FROM restaurants) +
    (SELECT COUNT(*) FROM restaurant_compliance) +
    (SELECT COUNT(*) FROM menu_categories) +
    (SELECT COUNT(*) FROM menu_items) +
    (SELECT COUNT(*) FROM drivers) +
    (SELECT COUNT(*) FROM promotions)
    AS total_batch_1_records;
USE food_delivery_analytics;

-- =========================================================
-- DATA POPULATION – BATCH 2
-- Orders, order items, payments, deliveries,
-- applied promotions, and customer reviews
-- =========================================================

-- ---------------------------------------------------------
-- 9. ORDERS: 30 records
-- ---------------------------------------------------------

INSERT INTO orders
(customer_id, restaurant_id, address_id, order_date, order_status,
 subtotal, delivery_fee, tax_amount, discount_amount, total_amount,
 special_instructions)
VALUES
(1, 1, 1, '2026-05-01 12:15:00', 'Delivered',
 31.97, 4.99, 4.16, 5.00, 36.12, 'Mild spice'),

(4, 1, 6, '2026-05-02 18:40:00', 'Delivered',
 28.48, 4.99, 3.70, 0.00, 37.17, 'No onions'),

(3, 1, 3, '2026-05-04 13:10:00', 'Delivered',
 34.97, 4.99, 4.55, 3.00, 41.51, NULL),

(7, 1, 10, '2026-05-05 19:20:00', 'Delivered',
 34.48, 4.99, 4.48, 0.00, 43.95, 'Extra spicy'),

(10, 1, 14, '2026-05-07 17:35:00', 'Delivered',
 30.97, 4.99, 4.03, 4.00, 35.99, 'Pack chutney separately'),

(2, 2, 2, '2026-05-08 12:05:00', 'Delivered',
 24.48, 4.99, 3.18, 0.00, 32.65, NULL),

(5, 2, 7, '2026-05-10 18:10:00', 'Delivered',
 34.47, 4.99, 4.48, 5.00, 38.94, 'Extra cutlery'),

(8, 2, 12, '2026-05-12 19:45:00', 'Delivered',
 25.74, 4.99, 3.35, 0.00, 34.08, NULL),

(6, 2, 9, '2026-05-14 13:30:00', 'Delivered',
 39.97, 4.99, 5.20, 6.00, 44.16, 'Gluten-free packaging if possible'),

(10, 2, 15, '2026-05-16 20:00:00', 'Delivered',
 35.74, 4.99, 4.65, 0.00, 45.38, NULL),

(1, 3, 1, '2026-05-18 11:50:00', 'Delivered',
 27.97, 4.99, 3.64, 0.00, 36.60, 'Less oil'),

(4, 3, 6, '2026-05-19 18:25:00', 'Delivered',
 22.98, 4.99, 2.99, 3.00, 27.96, NULL),

(9, 3, 13, '2026-05-20 17:15:00', 'Delivered',
 23.48, 4.99, 3.05, 0.00, 31.52, 'No mushrooms'),

(7, 3, 11, '2026-05-21 19:10:00', 'Delivered',
 39.47, 4.99, 5.13, 5.00, 44.59, 'Include soy sauce'),

(3, 3, 3, '2026-05-22 12:40:00', 'Delivered',
 33.47, 4.99, 4.35, 0.00, 42.81, NULL),

(4, 4, 6, '2026-05-24 14:05:00', 'Delivered',
 27.48, 4.99, 3.57, 0.00, 36.04, 'Sauce on the side'),

(8, 4, 12, '2026-05-25 18:50:00', 'Delivered',
 30.47, 4.99, 3.96, 4.00, 35.42, NULL),

(10, 4, 14, '2026-05-27 19:35:00', 'Delivered',
 29.48, 4.99, 3.83, 0.00, 38.30, 'Extra pita bread'),

(3, 4, 5, '2026-05-28 13:20:00', 'Delivered',
 41.47, 4.99, 5.39, 6.00, 45.85, NULL),

(8, 4, 12, '2026-05-30 17:45:00', 'Delivered',
 25.98, 4.99, 3.38, 0.00, 34.35, 'No olives'),

(2, 5, 2, '2026-06-01 12:30:00', 'Delivered',
 20.48, 4.99, 2.66, 0.00, 28.13, NULL),

(5, 5, 7, '2026-06-02 18:15:00', 'Delivered',
 21.98, 4.99, 2.86, 3.00, 26.83, 'Extra ketchup'),

(7, 5, 10, '2026-06-03 19:40:00', 'Delivered',
 27.47, 4.99, 3.57, 0.00, 36.03, NULL),

(10, 5, 14, '2026-06-04 20:10:00', 'Delivered',
 36.47, 4.99, 4.74, 5.00, 41.20, 'No pickles'),

(9, 5, 13, '2026-06-05 13:00:00', 'Out for Delivery',
 20.98, 4.99, 2.73, 0.00, 28.70, NULL),

(1, 6, 1, '2026-06-06 12:20:00', 'Preparing',
 26.48, 4.99, 3.44, 0.00, 34.91, 'Medium salsa'),

(4, 6, 6, '2026-06-06 17:10:00', 'Cancelled',
 22.48, 4.99, 2.92, 3.00, 27.39, NULL),

(6, 6, 9, '2026-06-07 18:30:00', 'Delivered',
 27.98, 4.99, 3.64, 0.00, 36.61, 'No jalapeños'),

(7, 6, 11, '2026-06-08 19:15:00', 'Confirmed',
 37.47, 4.99, 4.87, 5.00, 42.33, 'Extra napkins'),

(10, 6, 15, '2026-06-09 20:05:00', 'Delivered',
 29.98, 4.99, 3.90, 0.00, 38.87, NULL);


-- ---------------------------------------------------------
-- 10. ORDER ITEMS: 60 records
-- Two items for every order
-- ---------------------------------------------------------

INSERT INTO order_items
(order_id, menu_item_id, quantity, unit_price)
VALUES
(1, 1, 1, 17.99),
(1, 4, 2, 6.99),

(2, 2, 1, 16.49),
(2, 5, 1, 11.99),

(3, 3, 2, 13.99),
(3, 4, 1, 6.99),

(4, 1, 1, 17.99),
(4, 2, 1, 16.49),

(5, 5, 2, 11.99),
(5, 4, 1, 6.99),

(6, 6, 1, 15.99),
(6, 9, 1, 8.49),

(7, 7, 1, 18.49),
(7, 10, 2, 7.99),

(8, 8, 1, 17.25),
(8, 9, 1, 8.49),

(9, 6, 2, 15.99),
(9, 10, 1, 7.99),

(10, 7, 1, 18.49),
(10, 8, 1, 17.25),

(11, 11, 1, 14.99),
(11, 14, 2, 6.49),

(12, 12, 1, 13.49),
(12, 15, 1, 9.49),

(13, 13, 1, 16.99),
(13, 14, 1, 6.49),

(14, 11, 2, 14.99),
(14, 15, 1, 9.49),

(15, 12, 2, 13.49),
(15, 14, 1, 6.49),

(16, 16, 1, 16.99),
(16, 19, 1, 10.49),

(17, 17, 1, 15.49),
(17, 20, 2, 7.49),

(18, 18, 1, 18.99),
(18, 19, 1, 10.49),

(19, 16, 2, 16.99),
(19, 20, 1, 7.49),

(20, 17, 1, 15.49),
(20, 19, 1, 10.49),

(21, 21, 1, 14.99),
(21, 24, 1, 5.49),

(22, 22, 1, 15.49),
(22, 25, 1, 6.49),

(23, 23, 1, 16.49),
(23, 24, 2, 5.49),

(24, 21, 2, 14.99),
(24, 25, 1, 6.49),

(25, 22, 1, 15.49),
(25, 24, 1, 5.49),

(26, 26, 1, 14.49),
(26, 29, 1, 11.99),

(27, 27, 1, 13.99),
(27, 30, 1, 8.49),

(28, 28, 1, 15.99),
(28, 29, 1, 11.99),

(29, 26, 2, 14.49),
(29, 30, 1, 8.49),

(30, 27, 1, 13.99),
(30, 28, 1, 15.99);


-- ---------------------------------------------------------
-- 11. PAYMENTS: 30 records
-- ---------------------------------------------------------

INSERT INTO payments
(order_id, payment_method, payment_status, payment_amount,
 transaction_reference, payment_date)
VALUES
(1, 'Credit Card', 'Completed', 36.12, 'TXN2026001', '2026-05-01 12:16:00'),
(2, 'Debit Card', 'Completed', 37.17, 'TXN2026002', '2026-05-02 18:41:00'),
(3, 'Digital Wallet', 'Completed', 41.51, 'TXN2026003', '2026-05-04 13:11:00'),
(4, 'Credit Card', 'Completed', 43.95, 'TXN2026004', '2026-05-05 19:21:00'),
(5, 'Debit Card', 'Completed', 35.99, 'TXN2026005', '2026-05-07 17:36:00'),

(6, 'Credit Card', 'Completed', 32.65, 'TXN2026006', '2026-05-08 12:06:00'),
(7, 'Digital Wallet', 'Completed', 38.94, 'TXN2026007', '2026-05-10 18:11:00'),
(8, 'Debit Card', 'Completed', 34.08, 'TXN2026008', '2026-05-12 19:46:00'),
(9, 'Credit Card', 'Completed', 44.16, 'TXN2026009', '2026-05-14 13:31:00'),
(10, 'Digital Wallet', 'Completed', 45.38, 'TXN2026010', '2026-05-16 20:01:00'),

(11, 'Debit Card', 'Completed', 36.60, 'TXN2026011', '2026-05-18 11:51:00'),
(12, 'Credit Card', 'Completed', 27.96, 'TXN2026012', '2026-05-19 18:26:00'),
(13, 'Cash', 'Completed', 31.52, 'TXN2026013', '2026-05-20 17:16:00'),
(14, 'Digital Wallet', 'Completed', 44.59, 'TXN2026014', '2026-05-21 19:11:00'),
(15, 'Credit Card', 'Completed', 42.81, 'TXN2026015', '2026-05-22 12:41:00'),

(16, 'Debit Card', 'Completed', 36.04, 'TXN2026016', '2026-05-24 14:06:00'),
(17, 'Credit Card', 'Completed', 35.42, 'TXN2026017', '2026-05-25 18:51:00'),
(18, 'Digital Wallet', 'Completed', 38.30, 'TXN2026018', '2026-05-27 19:36:00'),
(19, 'Debit Card', 'Completed', 45.85, 'TXN2026019', '2026-05-28 13:21:00'),
(20, 'Credit Card', 'Completed', 34.35, 'TXN2026020', '2026-05-30 17:46:00'),

(21, 'Cash', 'Completed', 28.13, 'TXN2026021', '2026-06-01 12:31:00'),
(22, 'Digital Wallet', 'Completed', 26.83, 'TXN2026022', '2026-06-02 18:16:00'),
(23, 'Credit Card', 'Completed', 36.03, 'TXN2026023', '2026-06-03 19:41:00'),
(24, 'Debit Card', 'Completed', 41.20, 'TXN2026024', '2026-06-04 20:11:00'),
(25, 'Credit Card', 'Completed', 28.70, 'TXN2026025', '2026-06-05 13:01:00'),

(26, 'Digital Wallet', 'Completed', 34.91, 'TXN2026026', '2026-06-06 12:21:00'),
(27, 'Credit Card', 'Refunded', 27.39, 'TXN2026027', '2026-06-06 17:11:00'),
(28, 'Debit Card', 'Completed', 36.61, 'TXN2026028', '2026-06-07 18:31:00'),
(29, 'Credit Card', 'Pending', 42.33, 'TXN2026029', '2026-06-08 19:16:00'),
(30, 'Digital Wallet', 'Completed', 38.87, 'TXN2026030', '2026-06-09 20:06:00');


-- ---------------------------------------------------------
-- 12. DELIVERIES: 30 records
-- ---------------------------------------------------------

INSERT INTO deliveries
(order_id, driver_id, assigned_at, pickup_time, delivered_time,
 estimated_minutes, actual_minutes, delivery_distance_km,
 delivery_status)
VALUES
(1, 1, '2026-05-01 12:25:00', '2026-05-01 12:45:00',
 '2026-05-01 13:08:00', 40, 43, 6.20, 'Delivered'),

(2, 2, '2026-05-02 18:50:00', '2026-05-02 19:15:00',
 '2026-05-02 19:42:00', 45, 52, 8.40, 'Delivered'),

(3, 3, '2026-05-04 13:20:00', '2026-05-04 13:42:00',
 '2026-05-04 14:02:00', 38, 42, 5.80, 'Delivered'),

(4, 4, '2026-05-05 19:30:00', '2026-05-05 19:55:00',
 '2026-05-05 20:18:00', 42, 48, 7.10, 'Delivered'),

(5, 5, '2026-05-07 17:45:00', '2026-05-07 18:10:00',
 '2026-05-07 18:36:00', 45, 51, 7.90, 'Delivered'),

(6, 6, '2026-05-08 12:15:00', '2026-05-08 12:38:00',
 '2026-05-08 13:00:00', 40, 45, 6.50, 'Delivered'),

(7, 7, '2026-05-10 18:20:00', '2026-05-10 18:48:00',
 '2026-05-10 19:18:00', 50, 58, 9.20, 'Delivered'),

(8, 1, '2026-05-12 19:55:00', '2026-05-12 20:20:00',
 '2026-05-12 20:44:00', 45, 49, 7.40, 'Delivered'),

(9, 2, '2026-05-14 13:40:00', '2026-05-14 14:05:00',
 '2026-05-14 14:34:00', 48, 54, 8.70, 'Delivered'),

(10, 3, '2026-05-16 20:10:00', '2026-05-16 20:38:00',
 '2026-05-16 21:05:00', 48, 55, 8.10, 'Delivered'),

(11, 4, '2026-05-18 12:00:00', '2026-05-18 12:22:00',
 '2026-05-18 12:46:00', 40, 46, 6.80, 'Delivered'),

(12, 5, '2026-05-19 18:35:00', '2026-05-19 18:58:00',
 '2026-05-19 19:22:00', 42, 47, 7.00, 'Delivered'),

(13, 6, '2026-05-20 17:25:00', '2026-05-20 17:50:00',
 '2026-05-20 18:12:00', 40, 47, 6.30, 'Delivered'),

(14, 7, '2026-05-21 19:20:00', '2026-05-21 19:47:00',
 '2026-05-21 20:18:00', 50, 58, 9.40, 'Delivered'),

(15, 1, '2026-05-22 12:50:00', '2026-05-22 13:15:00',
 '2026-05-22 13:38:00', 43, 48, 6.90, 'Delivered'),

(16, 2, '2026-05-24 14:15:00', '2026-05-24 14:38:00',
 '2026-05-24 15:00:00', 40, 45, 6.10, 'Delivered'),

(17, 3, '2026-05-25 19:00:00', '2026-05-25 19:26:00',
 '2026-05-25 19:55:00', 48, 55, 8.30, 'Delivered'),

(18, 4, '2026-05-27 19:45:00', '2026-05-27 20:12:00',
 '2026-05-27 20:40:00', 48, 55, 8.00, 'Delivered'),

(19, 5, '2026-05-28 13:30:00', '2026-05-28 13:55:00',
 '2026-05-28 14:25:00', 50, 55, 9.00, 'Delivered'),

(20, 6, '2026-05-30 17:55:00', '2026-05-30 18:20:00',
 '2026-05-30 18:44:00', 44, 49, 7.20, 'Delivered'),

(21, 7, '2026-06-01 12:40:00', '2026-06-01 13:02:00',
 '2026-06-01 13:24:00', 40, 44, 6.00, 'Delivered'),

(22, 1, '2026-06-02 18:25:00', '2026-06-02 18:50:00',
 '2026-06-02 19:14:00', 43, 49, 7.30, 'Delivered'),

(23, 2, '2026-06-03 19:50:00', '2026-06-03 20:15:00',
 '2026-06-03 20:42:00', 47, 52, 8.20, 'Delivered'),

(24, 3, '2026-06-04 20:20:00', '2026-06-04 20:48:00',
 '2026-06-04 21:15:00', 50, 55, 8.80, 'Delivered'),

(25, 4, '2026-06-05 13:10:00', '2026-06-05 13:38:00',
 NULL, 48, NULL, 8.40, 'Picked Up'),

(26, 5, '2026-06-06 12:30:00', NULL,
 NULL, 42, NULL, 6.70, 'Assigned'),

(27, 6, '2026-06-06 17:20:00', NULL,
 NULL, 40, NULL, 5.90, 'Failed'),

(28, 7, '2026-06-07 18:40:00', '2026-06-07 19:05:00',
 '2026-06-07 19:32:00', 47, 52, 8.10, 'Delivered'),

(29, 1, '2026-06-08 19:25:00', NULL,
 NULL, 45, NULL, 7.50, 'Assigned'),

(30, 2, '2026-06-09 20:15:00', '2026-06-09 20:42:00',
 '2026-06-09 21:08:00', 48, 53, 8.60, 'Delivered');


-- ---------------------------------------------------------
-- 13. ORDER PROMOTIONS: 13 records
-- ---------------------------------------------------------

INSERT INTO order_promotions
(order_id, promotion_id, discount_applied)
VALUES
(1, 2, 5.00),
(3, 1, 3.00),
(5, 6, 4.00),
(7, 2, 5.00),
(9, 3, 6.00),
(12, 1, 3.00),
(14, 2, 5.00),
(17, 6, 4.00),
(19, 3, 6.00),
(22, 1, 3.00),
(24, 2, 5.00),
(27, 1, 3.00),
(29, 2, 5.00);


-- ---------------------------------------------------------
-- 14. CUSTOMER REVIEWS: 20 records
-- Reviews are provided only for delivered orders
-- ---------------------------------------------------------

INSERT INTO customer_reviews
(order_id, customer_id, restaurant_rating, driver_rating,
 review_text, review_date)
VALUES
(1, 1, 5, 5, 'Excellent food and fast delivery.',
 '2026-05-01 14:10:00'),

(2, 4, 4, 4, 'Good food and careful packaging.',
 '2026-05-02 20:20:00'),

(3, 3, 5, 4, 'The dal was fresh and flavourful.',
 '2026-05-04 15:00:00'),

(4, 7, 4, 5, 'Great service and correct spice level.',
 '2026-05-05 21:00:00'),

(5, 10, 5, 4, 'Very good appetizers.',
 '2026-05-07 19:15:00'),

(6, 2, 4, 4, 'Pizza arrived warm and fresh.',
 '2026-05-08 14:00:00'),

(7, 5, 5, 5, 'Excellent pasta and quick delivery.',
 '2026-05-10 20:00:00'),

(8, 8, 4, 4, 'Lasagna was tasty.',
 '2026-05-12 21:30:00'),

(9, 6, 5, 4, 'Good portions and professional service.',
 '2026-05-14 15:20:00'),

(10, 10, 4, 5, 'The food was well prepared.',
 '2026-05-16 22:00:00'),

(11, 1, 4, 4, 'Fresh food with good flavour.',
 '2026-05-18 13:30:00'),

(12, 4, 5, 5, 'Fast delivery and excellent noodles.',
 '2026-05-19 20:00:00'),

(14, 7, 4, 4, 'Good taste but slightly delayed.',
 '2026-05-21 21:00:00'),

(16, 4, 5, 5, 'Very fresh shawarma and salad.',
 '2026-05-24 16:00:00'),

(17, 8, 4, 4, 'Falafel was fresh and well packed.',
 '2026-05-25 21:00:00'),

(18, 10, 5, 5, 'Excellent Mediterranean meal.',
 '2026-05-27 21:30:00'),

(20, 8, 4, 4, 'Good food and friendly driver.',
 '2026-05-30 19:30:00'),

(21, 2, 4, 5, 'Burger was hot and delivered quickly.',
 '2026-06-01 14:00:00'),

(23, 7, 5, 4, 'Plant-based burger was excellent.',
 '2026-06-03 21:20:00'),

(28, 6, 4, 5, 'Quesadilla was tasty and fresh.',
 '2026-06-07 20:30:00');


-- =========================================================
-- VALIDATION QUERIES
-- =========================================================

SELECT COUNT(*) AS order_count
FROM orders;

SELECT COUNT(*) AS order_item_count
FROM order_items;

SELECT COUNT(*) AS payment_count
FROM payments;

SELECT COUNT(*) AS delivery_count
FROM deliveries;

SELECT COUNT(*) AS applied_promotion_count
FROM order_promotions;

SELECT COUNT(*) AS review_count
FROM customer_reviews;

-- Confirms the total number of records across all 15 tables
SELECT
    (SELECT COUNT(*) FROM customers) +
    (SELECT COUNT(*) FROM customer_addresses) +
    (SELECT COUNT(*) FROM restaurants) +
    (SELECT COUNT(*) FROM restaurant_compliance) +
    (SELECT COUNT(*) FROM menu_categories) +
    (SELECT COUNT(*) FROM menu_items) +
    (SELECT COUNT(*) FROM drivers) +
    (SELECT COUNT(*) FROM orders) +
    (SELECT COUNT(*) FROM order_items) +
    (SELECT COUNT(*) FROM payments) +
    (SELECT COUNT(*) FROM deliveries) +
    (SELECT COUNT(*) FROM promotions) +
    (SELECT COUNT(*) FROM order_promotions) +
    (SELECT COUNT(*) FROM customer_reviews) +
    (SELECT COUNT(*) FROM audit_logs)
    AS total_database_records;
USE food_delivery_analytics;

-- =========================================================
-- STORED PROCEDURE 1
-- Updates an order status and records the change automatically
-- =========================================================

DELIMITER $$

CREATE PROCEDURE sp_update_order_status (
    IN p_order_id INT,
    IN p_new_status VARCHAR(30)
)
BEGIN
    UPDATE orders
    SET order_status = p_new_status
    WHERE order_id = p_order_id;
END$$


-- =========================================================
-- STORED PROCEDURE 2
-- Assigns a driver to an order and creates a delivery record
-- =========================================================

CREATE PROCEDURE sp_assign_driver (
    IN p_order_id INT,
    IN p_driver_id INT,
    IN p_estimated_minutes INT,
    IN p_delivery_distance DECIMAL(6,2)
)
BEGIN
    INSERT INTO deliveries (
        order_id,
        driver_id,
        assigned_at,
        estimated_minutes,
        delivery_distance_km,
        delivery_status
    )
    VALUES (
        p_order_id,
        p_driver_id,
        CURRENT_TIMESTAMP,
        p_estimated_minutes,
        p_delivery_distance,
        'Assigned'
    );

    UPDATE drivers
    SET driver_status = 'Busy'
    WHERE driver_id = p_driver_id;

    UPDATE orders
    SET order_status = 'Out for Delivery'
    WHERE order_id = p_order_id;
END$$


-- =========================================================
-- STORED PROCEDURE 3
-- Returns restaurant revenue for a selected date range
-- =========================================================

CREATE PROCEDURE sp_restaurant_revenue (
    IN p_restaurant_id INT,
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT
        r.restaurant_id,
        r.restaurant_name,
        COUNT(o.order_id) AS total_orders,
        ROUND(SUM(o.total_amount), 2) AS total_revenue
    FROM restaurants r
    JOIN orders o
        ON r.restaurant_id = o.restaurant_id
    WHERE r.restaurant_id = p_restaurant_id
      AND DATE(o.order_date) BETWEEN p_start_date AND p_end_date
      AND o.order_status = 'Delivered'
    GROUP BY
        r.restaurant_id,
        r.restaurant_name;
END$$


-- =========================================================
-- TRIGGER 1
-- Recalculates order subtotal and total after an order item is inserted
-- =========================================================

CREATE TRIGGER trg_after_order_item_insert
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    UPDATE orders
    SET
        subtotal = (
            SELECT COALESCE(SUM(item_total), 0)
            FROM order_items
            WHERE order_id = NEW.order_id
        ),
        total_amount = (
            SELECT COALESCE(SUM(item_total), 0)
            FROM order_items
            WHERE order_id = NEW.order_id
        ) + delivery_fee + tax_amount - discount_amount
    WHERE order_id = NEW.order_id;
END$$


-- =========================================================
-- TRIGGER 2
-- Records order-status changes in the audit_logs table
-- =========================================================

CREATE TRIGGER trg_after_order_status_update
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF OLD.order_status <> NEW.order_status THEN
        INSERT INTO audit_logs (
            table_name,
            record_id,
            action_type,
            old_values,
            new_values,
            changed_by
        )
        VALUES (
            'orders',
            NEW.order_id,
            'UPDATE',
            JSON_OBJECT(
                'order_status', OLD.order_status,
                'total_amount', OLD.total_amount
            ),
            JSON_OBJECT(
                'order_status', NEW.order_status,
                'total_amount', NEW.total_amount
            ),
            CURRENT_USER()
        );
    END IF;
END$$


-- =========================================================
-- TRIGGER 3
-- Marks a driver as available after delivery completion
-- =========================================================

CREATE TRIGGER trg_after_delivery_complete
AFTER UPDATE ON deliveries
FOR EACH ROW
BEGIN
    IF OLD.delivery_status <> 'Delivered'
       AND NEW.delivery_status = 'Delivered' THEN

        UPDATE drivers
        SET driver_status = 'Available'
        WHERE driver_id = NEW.driver_id;

        UPDATE orders
        SET order_status = 'Delivered'
        WHERE order_id = NEW.order_id;
    END IF;
END$$


-- =========================================================
-- TRIGGER 4
-- Prevents reviews for orders that are not delivered
-- =========================================================

CREATE TRIGGER trg_before_review_insert
BEFORE INSERT ON customer_reviews
FOR EACH ROW
BEGIN
    DECLARE v_order_status VARCHAR(30);
    DECLARE v_order_customer INT;

    SELECT order_status, customer_id
    INTO v_order_status, v_order_customer
    FROM orders
    WHERE order_id = NEW.order_id;

    IF v_order_status <> 'Delivered' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'A review can only be submitted for a delivered order.';
    END IF;

    IF v_order_customer <> NEW.customer_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'The review customer must match the order customer.';
    END IF;
END$$

DELIMITER ;


-- =========================================================
-- VALIDATION QUERIES
-- =========================================================

SHOW PROCEDURE STATUS
WHERE Db = 'food_delivery_analytics';

SHOW TRIGGERS
FROM food_delivery_analytics;
USE food_delivery_analytics;

-- =========================================================
-- DML DEMONSTRATION
-- INSERT, UPDATE, DELETE, JSON UPDATE, AND XML UPDATE
-- =========================================================

-- ---------------------------------------------------------
-- 1. INSERT OPERATION
-- Adds a temporary promotion record
-- ---------------------------------------------------------

INSERT INTO promotions (
    promotion_code,
    promotion_name,
    discount_type,
    discount_value,
    start_date,
    end_date,
    minimum_order_amount,
    is_active
)
VALUES (
    'TEST10',
    'Temporary Test Promotion',
    'Percentage',
    10.00,
    '2026-06-01',
    '2026-06-30',
    25.00,
    TRUE
);

SELECT *
FROM promotions
WHERE promotion_code = 'TEST10';


-- ---------------------------------------------------------
-- 2. UPDATE OPERATION
-- Updates the temporary promotion
-- ---------------------------------------------------------

UPDATE promotions
SET
    discount_value = 12.00,
    minimum_order_amount = 30.00
WHERE promotion_code = 'TEST10';

SELECT *
FROM promotions
WHERE promotion_code = 'TEST10';


-- ---------------------------------------------------------
-- 3. DELETE OPERATION
-- Removes the temporary promotion after testing
-- ---------------------------------------------------------

DELETE FROM promotions
WHERE promotion_code = 'TEST10';

SELECT *
FROM promotions
WHERE promotion_code = 'TEST10';


-- ---------------------------------------------------------
-- 4. JSON UPDATE
-- Updates customer notification preference and adds
-- a loyalty level inside the JSON document
-- ---------------------------------------------------------

UPDATE customers
SET preferences_json = JSON_SET(
    preferences_json,
    '$.notification_method', 'Email',
    '$.loyalty_level', 'Gold'
)
WHERE customer_id = 1;

SELECT
    customer_id,
    first_name,
    last_name,
    preferences_json,
    JSON_UNQUOTE(
        JSON_EXTRACT(
            preferences_json,
            '$.notification_method'
        )
    ) AS notification_method,
    JSON_UNQUOTE(
        JSON_EXTRACT(
            preferences_json,
            '$.loyalty_level'
        )
    ) AS loyalty_level
FROM customers
WHERE customer_id = 1;


-- ---------------------------------------------------------
-- 5. JSON ARRAY UPDATE
-- Adds a preferred cuisine to the customer JSON array
-- ---------------------------------------------------------

UPDATE customers
SET preferences_json = JSON_ARRAY_APPEND(
    preferences_json,
    '$.preferred_cuisines',
    'Mediterranean'
)
WHERE customer_id = 1;

SELECT
    customer_id,
    JSON_EXTRACT(
        preferences_json,
        '$.preferred_cuisines'
    ) AS preferred_cuisines
FROM customers
WHERE customer_id = 1;


-- ---------------------------------------------------------
-- 6. XML UPDATE USING STRING MANIPULATION
-- Changes inspection status from Conditional to Passed
-- ---------------------------------------------------------

UPDATE restaurant_compliance
SET compliance_xml = REPLACE(
    compliance_xml,
    '<inspectionStatus>Conditional</inspectionStatus>',
    '<inspectionStatus>Passed</inspectionStatus>'
)
WHERE restaurant_id = 3;

SELECT
    restaurant_id,
    compliance_xml
FROM restaurant_compliance
WHERE restaurant_id = 3;


-- ---------------------------------------------------------
-- 7. XML EXTRACTION
-- Extracts the inspection status from XML stored as TEXT
-- ---------------------------------------------------------

SELECT
    restaurant_id,
    SUBSTRING_INDEX(
        SUBSTRING_INDEX(
            compliance_xml,
            '</inspectionStatus>',
            1
        ),
        '<inspectionStatus>',
        -1
    ) AS inspection_status
FROM restaurant_compliance;


-- =========================================================
-- REFERENTIAL-INTEGRITY VALIDATION
-- =========================================================

-- Confirms that every order has a valid customer
SELECT
    o.order_id,
    o.customer_id,
    c.first_name,
    c.last_name
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;


-- Confirms that every order item has a valid order
-- and menu item
SELECT
    oi.order_item_id
FROM order_items oi
LEFT JOIN orders o
    ON oi.order_id = o.order_id
LEFT JOIN menu_items mi
    ON oi.menu_item_id = mi.menu_item_id
WHERE o.order_id IS NULL
   OR mi.menu_item_id IS NULL;


-- Confirms that every delivery has a valid order and driver
SELECT
    d.delivery_id
FROM deliveries d
LEFT JOIN orders o
    ON d.order_id = o.order_id
LEFT JOIN drivers dr
    ON d.driver_id = dr.driver_id
WHERE o.order_id IS NULL
   OR dr.driver_id IS NULL;


-- =========================================================
-- DATA COMPLETENESS VALIDATION
-- =========================================================

SELECT
    COUNT(*) AS total_orders,
    SUM(customer_id IS NULL) AS missing_customers,
    SUM(restaurant_id IS NULL) AS missing_restaurants,
    SUM(address_id IS NULL) AS missing_addresses,
    SUM(total_amount IS NULL) AS missing_order_totals
FROM orders;

USE food_delivery_analytics;

-- =========================================================
-- COMPLEX QUERY 1
-- Business question:
-- Which restaurants generate the highest monthly revenue?
--
-- Techniques:
-- Multiple-table join, grouping, aggregation, and window ranking
-- =========================================================

SELECT
    DATE_FORMAT(o.order_date, '%Y-%m') AS order_month,
    r.restaurant_id,
    r.restaurant_name,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(SUM(o.total_amount), 2) AS monthly_revenue,
    DENSE_RANK() OVER (
        PARTITION BY DATE_FORMAT(o.order_date, '%Y-%m')
        ORDER BY SUM(o.total_amount) DESC
    ) AS revenue_rank
FROM orders o
JOIN restaurants r
    ON o.restaurant_id = r.restaurant_id
WHERE o.order_status = 'Delivered'
GROUP BY
    DATE_FORMAT(o.order_date, '%Y-%m'),
    r.restaurant_id,
    r.restaurant_name
ORDER BY
    order_month,
    revenue_rank;


-- =========================================================
-- COMPLEX QUERY 2
-- Business question:
-- Which customers spend more than the average customer?
--
-- Techniques:
-- CTE, aggregation, subquery, and comparison
-- =========================================================

WITH customer_spending AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        COUNT(o.order_id) AS total_orders,
        ROUND(SUM(o.total_amount), 2) AS total_spending
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'Delivered'
    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
)
SELECT
    customer_id,
    customer_name,
    total_orders,
    total_spending
FROM customer_spending
WHERE total_spending > (
    SELECT AVG(total_spending)
    FROM customer_spending
)
ORDER BY total_spending DESC;


-- =========================================================
-- COMPLEX QUERY 3
-- Business question:
-- Which drivers experience the greatest delivery delays?
--
-- Techniques:
-- Multiple joins, aggregation, conditional calculation,
-- percentage calculation, and ranking
-- =========================================================

SELECT
    d.driver_id,
    CONCAT(d.first_name, ' ', d.last_name) AS driver_name,
    COUNT(dl.delivery_id) AS completed_deliveries,
    ROUND(AVG(dl.actual_minutes), 2) AS average_actual_minutes,
    ROUND(AVG(dl.estimated_minutes), 2) AS average_estimated_minutes,
    ROUND(
        AVG(dl.actual_minutes - dl.estimated_minutes),
        2
    ) AS average_delay_minutes,
    ROUND(
        100 * SUM(
            CASE
                WHEN dl.actual_minutes > dl.estimated_minutes
                THEN 1
                ELSE 0
            END
        ) / COUNT(dl.delivery_id),
        2
    ) AS delayed_delivery_percentage,
    DENSE_RANK() OVER (
        ORDER BY AVG(
            dl.actual_minutes - dl.estimated_minutes
        ) DESC
    ) AS delay_rank
FROM drivers d
JOIN deliveries dl
    ON d.driver_id = dl.driver_id
WHERE dl.delivery_status = 'Delivered'
GROUP BY
    d.driver_id,
    d.first_name,
    d.last_name
ORDER BY delay_rank;


-- =========================================================
-- COMPLEX QUERY 4
-- Business question:
-- Which menu items match a search keyword and belong to
-- restaurants with valid compliance status?
--
-- Techniques:
-- Full-text search, joins, XML text extraction, and filtering
-- =========================================================

SELECT
    mi.menu_item_id,
    mi.item_name,
    mi.description,
    mi.price,
    r.restaurant_name,
    r.cuisine_type,
    SUBSTRING_INDEX(
        SUBSTRING_INDEX(
            rc.compliance_xml,
            '</inspectionStatus>',
            1
        ),
        '<inspectionStatus>',
        -1
    ) AS inspection_status,
    MATCH(mi.item_name, mi.description)
    AGAINST('chicken' IN NATURAL LANGUAGE MODE) AS relevance_score
FROM menu_items mi
JOIN menu_categories mc
    ON mi.category_id = mc.category_id
JOIN restaurants r
    ON mc.restaurant_id = r.restaurant_id
JOIN restaurant_compliance rc
    ON r.restaurant_id = rc.restaurant_id
WHERE MATCH(mi.item_name, mi.description)
      AGAINST('chicken' IN NATURAL LANGUAGE MODE)
  AND SUBSTRING_INDEX(
        SUBSTRING_INDEX(
            rc.compliance_xml,
            '</inspectionStatus>',
            1
        ),
        '<inspectionStatus>',
        -1
      ) = 'Passed'
ORDER BY relevance_score DESC;


-- =========================================================
-- COMPLEX QUERY 5
-- Business question:
-- Which active customers prefer Indian food and how much
-- have they spent?
--
-- Techniques:
-- JSON extraction, JSON filtering, joins, and aggregation
-- =========================================================

SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    JSON_UNQUOTE(
        JSON_EXTRACT(
            c.preferences_json,
            '$.diet'
        )
    ) AS diet,
    JSON_EXTRACT(
        c.preferences_json,
        '$.preferred_cuisines'
    ) AS preferred_cuisines,
    COUNT(o.order_id) AS total_orders,
    ROUND(
        COALESCE(SUM(o.total_amount), 0),
        2
    ) AS total_spending
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
   AND o.order_status = 'Delivered'
WHERE c.customer_status = 'Active'
  AND JSON_CONTAINS(
        c.preferences_json,
        JSON_QUOTE('Indian'),
        '$.preferred_cuisines'
      )
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    c.preferences_json
ORDER BY total_spending DESC;


-- =========================================================
-- COMPLEX QUERY 6
-- Business question:
-- What is the daily order and revenue trend?
--
-- Techniques:
-- Aggregation and cumulative window function
-- =========================================================

SELECT
    DATE(order_date) AS order_day,
    COUNT(order_id) AS daily_orders,
    ROUND(SUM(total_amount), 2) AS daily_revenue,
    ROUND(
        SUM(SUM(total_amount)) OVER (
            ORDER BY DATE(order_date)
        ),
        2
    ) AS cumulative_revenue
FROM orders
WHERE order_status = 'Delivered'
GROUP BY DATE(order_date)
ORDER BY order_day;


-- =========================================================
-- MACHINE-LEARNING DATASET 1
-- Delivery-delay classification
--
-- Target:
-- is_delayed
--
-- The output can be exported to CSV and used to train a
-- classification model.
-- =========================================================

SELECT
    dl.delivery_id,
    dl.order_id,
    dl.driver_id,
    o.restaurant_id,
    HOUR(o.order_date) AS order_hour,
    DAYOFWEEK(o.order_date) AS day_of_week,
    o.subtotal,
    o.delivery_fee,
    (
        SELECT SUM(oi.quantity)
        FROM order_items oi
        WHERE oi.order_id = o.order_id
    ) AS total_item_quantity,
    dl.delivery_distance_km,
    dl.estimated_minutes,
    d.average_rating AS driver_average_rating,
    CASE
        WHEN dl.actual_minutes > dl.estimated_minutes
        THEN 1
        ELSE 0
    END AS is_delayed
FROM deliveries dl
JOIN orders o
    ON dl.order_id = o.order_id
JOIN drivers d
    ON dl.driver_id = d.driver_id
WHERE dl.delivery_status = 'Delivered'
  AND dl.actual_minutes IS NOT NULL;


-- =========================================================
-- MACHINE-LEARNING DATASET 2
-- Order-value regression
--
-- Target:
-- total_amount
--
-- The output can be used to predict the final value of a
-- customer order.
-- =========================================================

SELECT
    o.order_id,
    o.customer_id,
    o.restaurant_id,
    HOUR(o.order_date) AS order_hour,
    DAYOFWEEK(o.order_date) AS day_of_week,
    COUNT(oi.order_item_id) AS distinct_items,
    SUM(oi.quantity) AS total_quantity,
    ROUND(AVG(oi.unit_price), 2) AS average_item_price,
    o.delivery_fee,
    o.tax_amount,
    o.discount_amount,
    o.total_amount
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    o.order_id,
    o.customer_id,
    o.restaurant_id,
    o.order_date,
    o.delivery_fee,
    o.tax_amount,
    o.discount_amount,
    o.total_amount;


-- =========================================================
-- MACHINE-LEARNING DATASET 3
-- Customer segmentation
--
-- This output can be used for clustering customers based on
-- recency, frequency, spending, order value, and promotion use.
-- =========================================================

SELECT
    c.customer_id,
    COUNT(DISTINCT o.order_id) AS order_frequency,
    ROUND(
        COALESCE(SUM(o.total_amount), 0),
        2
    ) AS total_spending,
    ROUND(
        COALESCE(AVG(o.total_amount), 0),
        2
    ) AS average_order_value,
    DATEDIFF(
        '2026-06-15',
        MAX(DATE(o.order_date))
    ) AS recency_days,
    COUNT(DISTINCT op.promotion_id) AS promotions_used,
    ROUND(
        COALESCE(AVG(cr.restaurant_rating), 0),
        2
    ) AS average_restaurant_rating,
    JSON_UNQUOTE(
        JSON_EXTRACT(
            c.preferences_json,
            '$.diet'
        )
    ) AS diet
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
LEFT JOIN order_promotions op
    ON o.order_id = op.order_id
LEFT JOIN customer_reviews cr
    ON o.order_id = cr.order_id
GROUP BY
    c.customer_id,
    c.preferences_json
ORDER BY c.customer_id;

