-- ============================================================
-- XenoBiz MySQL Database Schema
-- Shop/Admin Account & Subscription Billing
-- ============================================================

-- ============================================================
-- 1. ADMIN ACCOUNTS (DEDICATED DATABASE / TABLE)
-- ============================================================

CREATE TABLE IF NOT EXISTS admins (
    id VARCHAR(36) PRIMARY KEY,

    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    login_id VARCHAR(100) UNIQUE,

    password_hash TEXT NOT NULL,

    status VARCHAR(20) DEFAULT 'active',
    role VARCHAR(20) DEFAULT 'ADMIN',

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login_at TIMESTAMP
);


-- ============================================================
-- 2. SHOPS / BUSINESS ACCOUNTS
-- ============================================================

CREATE TABLE IF NOT EXISTS shops (
    id VARCHAR(36) PRIMARY KEY,

    shop_name VARCHAR(150) NOT NULL,
    owner_name VARCHAR(150) NOT NULL,

    email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(50),

    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    country VARCHAR(100) DEFAULT 'India',
    postal_code VARCHAR(20),

    gst_number VARCHAR(50),
    business_type VARCHAR(50),

    login_id VARCHAR(100) UNIQUE,
    password_hash TEXT NOT NULL,

    status VARCHAR(20) DEFAULT 'active',
    is_verified BOOLEAN DEFAULT TRUE,

    role VARCHAR(20) DEFAULT 'OWNER',

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login_at TIMESTAMP
);


-- ============================================================
-- 2. SUBSCRIPTION PLANS
-- ============================================================

CREATE TABLE IF NOT EXISTS plans (
    id VARCHAR(36) PRIMARY KEY,

    name VARCHAR(100) NOT NULL,
    description TEXT,

    price DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    currency VARCHAR(10) DEFAULT 'INR',

    billing_cycle VARCHAR(20) DEFAULT 'monthly',

    features JSON DEFAULT ('[]'),

    is_active BOOLEAN DEFAULT TRUE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- 3. SUBSCRIPTIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS subscriptions (
    id VARCHAR(36) PRIMARY KEY,

    shop_id VARCHAR(36) NOT NULL,
    plan_id VARCHAR(36) NOT NULL,

    plan_name VARCHAR(100) NOT NULL,

    status VARCHAR(20) DEFAULT 'active',

    start_date TIMESTAMP NOT NULL,
    end_date TIMESTAMP NOT NULL,
    renewal_date TIMESTAMP,

    billing_cycle VARCHAR(20) DEFAULT 'monthly',

    amount DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    currency VARCHAR(10) DEFAULT 'INR',

    auto_renew BOOLEAN DEFAULT TRUE,

    provider VARCHAR(50) DEFAULT 'razorpay',
    provider_subscription_id VARCHAR(100),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_subscription_shop
        FOREIGN KEY (shop_id)
        REFERENCES shops(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_subscription_plan
        FOREIGN KEY (plan_id)
        REFERENCES plans(id)
);


-- ============================================================
-- 4. PAYMENT HISTORY
-- ============================================================

CREATE TABLE IF NOT EXISTS payments (
    id VARCHAR(36) PRIMARY KEY,

    shop_id VARCHAR(36) NOT NULL,

    subscription_id VARCHAR(36),
    plan_id VARCHAR(36),

    amount DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    currency VARCHAR(10) DEFAULT 'INR',

    payment_method VARCHAR(50) DEFAULT 'UPI',

    provider VARCHAR(50) DEFAULT 'razorpay',

    transaction_id VARCHAR(100),
    provider_payment_id VARCHAR(100),

    status VARCHAR(20) DEFAULT 'successful',

    paid_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    failure_reason TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_payment_shop
        FOREIGN KEY (shop_id)
        REFERENCES shops(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_payment_subscription
        FOREIGN KEY (subscription_id)
        REFERENCES subscriptions(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_payment_plan
        FOREIGN KEY (plan_id)
        REFERENCES plans(id)
        ON DELETE SET NULL
);


-- ============================================================
-- 5. CUSTOMERS
-- ============================================================

CREATE TABLE IF NOT EXISTS customers (
    id VARCHAR(36) PRIMARY KEY,

    shop_id VARCHAR(36),

    name VARCHAR(150) NOT NULL,
    email VARCHAR(150),
    phone VARCHAR(50),

    city VARCHAR(100),
    state VARCHAR(100),
    country VARCHAR(100) DEFAULT 'India',

    status VARCHAR(20) DEFAULT 'active',

    total_spent DECIMAL(12, 2) DEFAULT 0.00,
    total_purchases INT DEFAULT 0,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_customer_shop
        FOREIGN KEY (shop_id)
        REFERENCES shops(id)
        ON DELETE SET NULL
);


-- ============================================================
-- 6. APP CONFIGURATION
-- ============================================================

CREATE TABLE IF NOT EXISTS app_configs (
    id VARCHAR(36) PRIMARY KEY,

    category VARCHAR(50) NOT NULL,
    `key` VARCHAR(100) NOT NULL,
    `value` JSON NOT NULL DEFAULT ('{}'),
    description TEXT,

    updated_by VARCHAR(150),
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_config_category_key UNIQUE(category, `key`)
);


-- ============================================================
-- 7. FEATURE FLAGS
-- ============================================================

CREATE TABLE IF NOT EXISTS feature_flags (
    id VARCHAR(36) PRIMARY KEY,

    `key` VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT,

    is_enabled BOOLEAN DEFAULT FALSE,
    environment VARCHAR(50) DEFAULT 'production',

    updated_by VARCHAR(150),
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- 8. AUDIT LOGS
-- ============================================================

CREATE TABLE IF NOT EXISTS audit_logs (
    id VARCHAR(36) PRIMARY KEY,

    admin_id VARCHAR(36),
    admin_name VARCHAR(150) NOT NULL,

    action VARCHAR(100) NOT NULL,
    target_type VARCHAR(100),
    target_id VARCHAR(100),

    details JSON DEFAULT ('{}'),
    ip_address VARCHAR(50),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- INDEXES
-- ============================================================
CREATE INDEX idx_admins_email
    ON admins(email);
CREATE INDEX idx_admins_login_id
    ON admins(login_id);
CREATE INDEX idx_shops_email
    ON shops(email);
CREATE INDEX idx_shops_login_id
    ON shops(login_id);
CREATE INDEX idx_subscriptions_shop
    ON subscriptions(shop_id);
CREATE INDEX idx_subscriptions_plan
    ON subscriptions(plan_id);
CREATE INDEX idx_payments_shop
    ON payments(shop_id);
CREATE INDEX idx_payments_subscription
    ON payments(subscription_id);
CREATE INDEX idx_payments_plan
    ON payments(plan_id);
CREATE INDEX idx_payments_transaction
    ON payments(transaction_id);
CREATE INDEX idx_customers_shop
    ON customers(shop_id);
CREATE INDEX idx_customers_email
    ON customers(email);
CREATE INDEX idx_audit_logs_admin
    ON audit_logs(admin_id);
CREATE INDEX idx_audit_logs_action
    ON audit_logs(action);


-- ============================================================
-- 9. CENTRAL FEATURE REGISTRY
-- ============================================================

CREATE TABLE IF NOT EXISTS features (
    id VARCHAR(36) PRIMARY KEY,
    `key` VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    category VARCHAR(50) NOT NULL DEFAULT 'General',
    icon VARCHAR(50),
    status VARCHAR(20) DEFAULT 'active',
    rollout_status VARCHAR(20) DEFAULT 'ga',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- 10. PLAN FEATURES ALLOCATION
-- ============================================================

CREATE TABLE IF NOT EXISTS plan_features (
    id VARCHAR(36) PRIMARY KEY,
    plan_id VARCHAR(36) NOT NULL,
    feature_id VARCHAR(36) NOT NULL,
    access_level VARCHAR(20) DEFAULT 'Enabled',
    limit_value INT DEFAULT NULL,
    is_enabled BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_plan_feature UNIQUE(plan_id, feature_id),
    CONSTRAINT fk_pf_plan FOREIGN KEY (plan_id) REFERENCES plans(id) ON DELETE CASCADE,
    CONSTRAINT fk_pf_feature FOREIGN KEY (feature_id) REFERENCES features(id) ON DELETE CASCADE
);


-- ============================================================
-- 11. BUSINESS FEATURE OVERRIDES
-- ============================================================

CREATE TABLE IF NOT EXISTS business_overrides (
    id VARCHAR(36) PRIMARY KEY,
    shop_id VARCHAR(36) NOT NULL,
    feature_id VARCHAR(36) NOT NULL,
    override_type VARCHAR(20) DEFAULT 'enable',
    access_level VARCHAR(20) DEFAULT 'Enabled',
    limit_value INT DEFAULT NULL,
    reason TEXT NOT NULL,
    granted_by VARCHAR(150),
    expires_at TIMESTAMP DEFAULT NULL,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_business_feature_override UNIQUE(shop_id, feature_id),
    CONSTRAINT fk_bo_shop FOREIGN KEY (shop_id) REFERENCES shops(id) ON DELETE CASCADE,
    CONSTRAINT fk_bo_feature FOREIGN KEY (feature_id) REFERENCES features(id) ON DELETE CASCADE
);


-- ============================================================
-- 12. PLATFORM ANNOUNCEMENTS
-- ============================================================

CREATE TABLE IF NOT EXISTS announcements (
    id VARCHAR(36) PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    type VARCHAR(20) DEFAULT 'info',
    target_type VARCHAR(20) DEFAULT 'all',
    target_value VARCHAR(100) DEFAULT NULL,
    priority VARCHAR(20) DEFAULT 'normal',
    is_active BOOLEAN DEFAULT TRUE,
    is_dismissible BOOLEAN DEFAULT TRUE,
    start_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- ADDITIONAL SUPER ADMIN INDEXES
-- ============================================================
CREATE INDEX idx_features_key ON features(`key`);
CREATE INDEX idx_features_category ON features(category);
CREATE INDEX idx_plan_features_plan ON plan_features(plan_id);
CREATE INDEX idx_business_overrides_shop ON business_overrides(shop_id);
CREATE INDEX idx_announcements_active ON announcements(is_active);


-- ============================================================
-- 13. MULTI-BUSINESS IDENTITY & RBAC SECURITY
-- ============================================================

CREATE TABLE IF NOT EXISTS business_profiles (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) UNIQUE NOT NULL,
    display_name VARCHAR(150) NOT NULL,
    legal_name VARCHAR(150),
    logo_url TEXT,
    email VARCHAR(150),
    phone VARCHAR(50),
    website VARCHAR(150),
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    country VARCHAR(100) DEFAULT 'India',
    pincode VARCHAR(20),
    gstin VARCHAR(50),
    pan VARCHAR(50),
    currency VARCHAR(10) DEFAULT 'INR',
    timezone VARCHAR(50) DEFAULT 'Asia/Kolkata',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(36) PRIMARY KEY,
    email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(50),
    username VARCHAR(100) UNIQUE,
    name VARCHAR(150) NOT NULL,
    avatar_url TEXT,
    password_hash TEXT,
    auth_provider VARCHAR(50) DEFAULT 'local',
    auth_provider_id VARCHAR(100),
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS roles (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS permissions (
    id VARCHAR(36) PRIMARY KEY,
    code VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(150) NOT NULL
);

CREATE TABLE IF NOT EXISTS role_permissions (
    role_id VARCHAR(36) NOT NULL,
    permission_id VARCHAR(36) NOT NULL,
    PRIMARY KEY (role_id, permission_id),
    FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE CASCADE,
    FOREIGN KEY (permission_id) REFERENCES permissions(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS business_users (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    user_id VARCHAR(36) NOT NULL,
    role_id VARCHAR(36),
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_business_user UNIQUE(business_id, user_id),
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE SET NULL
);


-- ============================================================
-- 14. PARTIES & MASTER DATA (UNIFIED CUSTOMERS & SUPPLIERS)
-- ============================================================

CREATE TABLE IF NOT EXISTS parties (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    name VARCHAR(150) NOT NULL,
    display_name VARCHAR(150),
    phone VARCHAR(50),
    email VARCHAR(150),
    gstin VARCHAR(50),
    pan VARCHAR(50),
    party_type VARCHAR(20) DEFAULT 'customer',
    billing_address TEXT,
    shipping_address TEXT,
    credit_limit NUMERIC(18,2) DEFAULT 0.00,
    credit_days INT DEFAULT 0,
    opening_balance NUMERIC(18,2) DEFAULT 0.00,
    opening_balance_type VARCHAR(10) DEFAULT 'debit',
    notes TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS categories (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    parent_id VARCHAR(36),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (parent_id) REFERENCES categories(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS brands (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    name VARCHAR(100) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS units (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    name VARCHAR(50) NOT NULL,
    short_name VARCHAR(20) NOT NULL,
    decimal_allowed INT DEFAULT 0,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS taxes (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    name VARCHAR(100) NOT NULL,
    rate NUMERIC(6,2) NOT NULL DEFAULT 0.00,
    tax_type VARCHAR(20) DEFAULT 'gst',
    is_inclusive BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);


-- ============================================================
-- 15. PRODUCTS & SERVICES (ITEMS MASTER)
-- ============================================================

CREATE TABLE IF NOT EXISTS items (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    item_type VARCHAR(20) DEFAULT 'product',
    name VARCHAR(150) NOT NULL,
    sku VARCHAR(100),
    barcode VARCHAR(100),
    description TEXT,
    category_id VARCHAR(36),
    brand_id VARCHAR(36),
    unit_id VARCHAR(36),
    purchase_price NUMERIC(18,4) DEFAULT 0.0000,
    selling_price NUMERIC(18,4) DEFAULT 0.0000,
    tax_id VARCHAR(36),
    track_stock BOOLEAN DEFAULT TRUE,
    minimum_stock NUMERIC(18,4) DEFAULT 0.0000,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP,
    CONSTRAINT uq_business_sku UNIQUE(business_id, sku),
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
    FOREIGN KEY (brand_id) REFERENCES brands(id) ON DELETE SET NULL,
    FOREIGN KEY (unit_id) REFERENCES units(id) ON DELETE SET NULL,
    FOREIGN KEY (tax_id) REFERENCES taxes(id) ON DELETE SET NULL
);


-- ============================================================
-- 16. INVENTORY & WAREHOUSES
-- ============================================================

CREATE TABLE IF NOT EXISTS warehouses (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    name VARCHAR(100) NOT NULL,
    address TEXT,
    is_default BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS stock_transactions (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    item_id VARCHAR(36) NOT NULL,
    warehouse_id VARCHAR(36),
    transaction_type VARCHAR(30) NOT NULL,
    reference_type VARCHAR(50),
    reference_id VARCHAR(36),
    quantity_in NUMERIC(18,4) DEFAULT 0.0000 CHECK (quantity_in >= 0),
    quantity_out NUMERIC(18,4) DEFAULT 0.0000 CHECK (quantity_out >= 0),
    unit_cost NUMERIC(18,4) DEFAULT 0.0000,
    balance_after NUMERIC(18,4) DEFAULT 0.0000,
    transaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE CASCADE,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(id) ON DELETE SET NULL
);


-- ============================================================
-- 17. CHART OF ACCOUNTS & DOUBLE-ENTRY LEDGER
-- ============================================================

CREATE TABLE IF NOT EXISTS accounts (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    parent_id VARCHAR(36),
    code VARCHAR(50),
    name VARCHAR(150) NOT NULL,
    account_type VARCHAR(20) NOT NULL,
    opening_balance NUMERIC(18,2) DEFAULT 0.00,
    opening_balance_type VARCHAR(10) DEFAULT 'debit',
    is_system_account BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (parent_id) REFERENCES accounts(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS journal_entries (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    document_number VARCHAR(100) NOT NULL,
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    reference_type VARCHAR(50),
    reference_id VARCHAR(36),
    description TEXT,
    status VARCHAR(20) DEFAULT 'posted',
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS journal_entry_lines (
    id VARCHAR(36) PRIMARY KEY,
    journal_entry_id VARCHAR(36) NOT NULL,
    account_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    debit NUMERIC(18,2) DEFAULT 0.00 CHECK (debit >= 0),
    credit NUMERIC(18,2) DEFAULT 0.00 CHECK (credit >= 0),
    description TEXT,
    CONSTRAINT chk_debit_credit_mutually_exclusive CHECK (NOT (debit > 0 AND credit > 0)),
    FOREIGN KEY (journal_entry_id) REFERENCES journal_entries(id) ON DELETE CASCADE,
    FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL
);


-- ============================================================
-- 18. SALES & PURCHASES
-- ============================================================

CREATE TABLE IF NOT EXISTS sales (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date DATE,
    status VARCHAR(20) DEFAULT 'unpaid',
    subtotal NUMERIC(18,2) NOT NULL DEFAULT 0.00,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    round_off NUMERIC(18,2) DEFAULT 0.00,
    total_amount NUMERIC(18,2) NOT NULL DEFAULT 0.00,
    notes TEXT,
    terms TEXT,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS sale_items (
    id VARCHAR(36) PRIMARY KEY,
    sale_id VARCHAR(36) NOT NULL,
    item_id VARCHAR(36),
    description TEXT,
    quantity NUMERIC(18,4) NOT NULL DEFAULT 1.0000 CHECK (quantity > 0),
    unit_id VARCHAR(36),
    rate NUMERIC(18,4) NOT NULL DEFAULT 0.0000,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_rate NUMERIC(6,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    amount NUMERIC(18,2) NOT NULL DEFAULT 0.00,
    FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE SET NULL,
    FOREIGN KEY (unit_id) REFERENCES units(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS purchases (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date DATE,
    status VARCHAR(20) DEFAULT 'unpaid',
    subtotal NUMERIC(18,2) DEFAULT 0.00,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    round_off NUMERIC(18,2) DEFAULT 0.00,
    total_amount NUMERIC(18,2) DEFAULT 0.00,
    notes TEXT,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS purchase_items (
    id VARCHAR(36) PRIMARY KEY,
    purchase_id VARCHAR(36) NOT NULL,
    item_id VARCHAR(36),
    description TEXT,
    quantity NUMERIC(18,4) NOT NULL DEFAULT 1.0000 CHECK (quantity > 0),
    unit_id VARCHAR(36),
    rate NUMERIC(18,4) DEFAULT 0.0000,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_rate NUMERIC(6,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    amount NUMERIC(18,2) DEFAULT 0.00,
    FOREIGN KEY (purchase_id) REFERENCES purchases(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE SET NULL,
    FOREIGN KEY (unit_id) REFERENCES units(id) ON DELETE SET NULL
);


-- ============================================================
-- 19. PAYMENTS & ALLOCATIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS business_payments (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    account_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    payment_type VARCHAR(20) NOT NULL,
    payment_method VARCHAR(50) DEFAULT 'UPI',
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    amount NUMERIC(18,2) NOT NULL DEFAULT 0.00 CHECK (amount >= 0),
    reference_number VARCHAR(100),
    notes TEXT,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL,
    FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS payment_allocations (
    id VARCHAR(36) PRIMARY KEY,
    payment_id VARCHAR(36) NOT NULL,
    reference_type VARCHAR(50) NOT NULL,
    reference_id VARCHAR(36) NOT NULL,
    amount NUMERIC(18,2) NOT NULL DEFAULT 0.00 CHECK (amount > 0),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (payment_id) REFERENCES business_payments(id) ON DELETE CASCADE
);


-- ============================================================
-- 20. DOCUMENT PREFIXES & SETTINGS
-- ============================================================

CREATE TABLE IF NOT EXISTS document_prefixes (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    document_type VARCHAR(30) NOT NULL,
    prefix VARCHAR(20) NOT NULL DEFAULT 'INV-',
    starting_number INT DEFAULT 1,
    current_number INT DEFAULT 1,
    number_padding INT DEFAULT 5,
    financial_year_format VARCHAR(20) DEFAULT 'FY26',
    is_active BOOLEAN DEFAULT TRUE,
    CONSTRAINT uq_business_doctype UNIQUE(business_id, document_type),
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS gst_settings (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) UNIQUE NOT NULL,
    gstin VARCHAR(50),
    registration_type VARCHAR(50) DEFAULT 'regular',
    state_code VARCHAR(10) DEFAULT '06',
    taxpayer_type VARCHAR(50) DEFAULT 'regular',
    is_composition BOOLEAN DEFAULT FALSE,
    enable_gst BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE
);


-- ============================================================
-- MULTI-BUSINESS INDEXES
-- ============================================================
CREATE INDEX idx_parties_business ON parties(business_id);
CREATE INDEX idx_parties_type ON parties(party_type);
CREATE INDEX idx_items_business ON items(business_id);
CREATE INDEX idx_items_sku ON items(sku);
CREATE INDEX idx_sales_business ON sales(business_id);
CREATE INDEX idx_sales_date ON sales(date);
CREATE INDEX idx_sales_party ON sales(party_id);
CREATE INDEX idx_purchases_business ON purchases(business_id);
CREATE INDEX idx_business_payments_party ON business_payments(party_id);
CREATE INDEX idx_stock_trans_item ON stock_transactions(item_id);
CREATE INDEX idx_journal_entries_date ON journal_entries(date);