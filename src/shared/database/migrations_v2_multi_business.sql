-- ============================================================
-- Xenobiz Multi-Business MySQL Database Migration (V2)
-- Complete Enterprise Multi-Tenant Billing, Accounting & ERP Schema
-- ============================================================

-- ============================================================
-- 1. BUSINESS PROFILE & RBAC IDENTITY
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
-- 2. PARTIES & MASTER DATA (UNIFIED CUSTOMERS & SUPPLIERS)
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
    party_type VARCHAR(20) DEFAULT 'customer', -- 'customer', 'supplier', 'both', 'other'
    billing_address TEXT,
    shipping_address TEXT,
    credit_limit NUMERIC(18,2) DEFAULT 0.00,
    credit_days INT DEFAULT 0,
    opening_balance NUMERIC(18,2) DEFAULT 0.00,
    opening_balance_type VARCHAR(10) DEFAULT 'debit', -- 'debit', 'credit'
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
-- 3. PRODUCTS & SERVICES (ITEMS MASTER)
-- ============================================================

CREATE TABLE IF NOT EXISTS items (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    item_type VARCHAR(20) DEFAULT 'product', -- 'product', 'service'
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
-- 4. INVENTORY & WAREHOUSES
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
    transaction_type VARCHAR(30) NOT NULL, -- 'purchase', 'purchase_return', 'sale', 'sales_return', 'stock_adjustment', 'opening_stock', 'transfer_in', 'transfer_out'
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
-- 5. CHART OF ACCOUNTS & DOUBLE-ENTRY LEDGER
-- ============================================================

CREATE TABLE IF NOT EXISTS accounts (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    parent_id VARCHAR(36),
    code VARCHAR(50),
    name VARCHAR(150) NOT NULL,
    account_type VARCHAR(20) NOT NULL, -- 'asset', 'liability', 'equity', 'income', 'expense'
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
-- 6. SALES & SALES RETURNS
-- ============================================================

CREATE TABLE IF NOT EXISTS sales (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date DATE,
    status VARCHAR(20) DEFAULT 'unpaid', -- 'unpaid', 'partially_paid', 'paid', 'cancelled', 'draft'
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

CREATE TABLE IF NOT EXISTS sales_returns (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    original_sale_id VARCHAR(36),
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    status VARCHAR(20) DEFAULT 'processed',
    subtotal NUMERIC(18,2) DEFAULT 0.00,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    round_off NUMERIC(18,2) DEFAULT 0.00,
    total_amount NUMERIC(18,2) DEFAULT 0.00,
    reason TEXT,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL,
    FOREIGN KEY (original_sale_id) REFERENCES sales(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS sales_return_items (
    id VARCHAR(36) PRIMARY KEY,
    return_id VARCHAR(36) NOT NULL,
    item_id VARCHAR(36),
    quantity NUMERIC(18,4) NOT NULL CHECK (quantity > 0),
    rate NUMERIC(18,4) DEFAULT 0.0000,
    tax_rate NUMERIC(6,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    amount NUMERIC(18,2) DEFAULT 0.00,
    FOREIGN KEY (return_id) REFERENCES sales_returns(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE SET NULL
);


-- ============================================================
-- 7. PURCHASES & PURCHASE RETURNS
-- ============================================================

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

CREATE TABLE IF NOT EXISTS purchase_returns (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    original_purchase_id VARCHAR(36),
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    status VARCHAR(20) DEFAULT 'processed',
    subtotal NUMERIC(18,2) DEFAULT 0.00,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    round_off NUMERIC(18,2) DEFAULT 0.00,
    total_amount NUMERIC(18,2) DEFAULT 0.00,
    reason TEXT,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL,
    FOREIGN KEY (original_purchase_id) REFERENCES purchases(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS purchase_return_items (
    id VARCHAR(36) PRIMARY KEY,
    return_id VARCHAR(36) NOT NULL,
    item_id VARCHAR(36),
    quantity NUMERIC(18,4) NOT NULL CHECK (quantity > 0),
    rate NUMERIC(18,4) DEFAULT 0.0000,
    tax_rate NUMERIC(6,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    amount NUMERIC(18,2) DEFAULT 0.00,
    FOREIGN KEY (return_id) REFERENCES purchase_returns(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE SET NULL
);


-- ============================================================
-- 8. PAYMENTS & ALLOCATIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS business_payments (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    account_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    payment_type VARCHAR(20) NOT NULL, -- 'received', 'paid'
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
    reference_type VARCHAR(50) NOT NULL, -- 'sale', 'purchase', 'debit_note', 'credit_note'
    reference_id VARCHAR(36) NOT NULL,
    amount NUMERIC(18,2) NOT NULL DEFAULT 0.00 CHECK (amount > 0),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (payment_id) REFERENCES business_payments(id) ON DELETE CASCADE
);


-- ============================================================
-- 9. DEBIT & CREDIT NOTES, CONTRA, QUOTATIONS, CHALLANS
-- ============================================================

CREATE TABLE IF NOT EXISTS debit_notes (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    reference_type VARCHAR(50),
    reference_id VARCHAR(36),
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    reason TEXT,
    subtotal NUMERIC(18,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    total_amount NUMERIC(18,2) DEFAULT 0.00,
    status VARCHAR(20) DEFAULT 'active',
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS credit_notes (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    reference_type VARCHAR(50),
    reference_id VARCHAR(36),
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    reason TEXT,
    subtotal NUMERIC(18,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    total_amount NUMERIC(18,2) DEFAULT 0.00,
    status VARCHAR(20) DEFAULT 'active',
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS contra_transactions (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    document_number VARCHAR(100) NOT NULL,
    from_account_id VARCHAR(36) NOT NULL,
    to_account_id VARCHAR(36) NOT NULL,
    amount NUMERIC(18,2) NOT NULL DEFAULT 0.00 CHECK (amount > 0),
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    reference_number VARCHAR(100),
    description TEXT,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (from_account_id) REFERENCES accounts(id) ON DELETE CASCADE,
    FOREIGN KEY (to_account_id) REFERENCES accounts(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS quotations (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    party_id VARCHAR(36),
    document_number VARCHAR(100) NOT NULL,
    date DATE NOT NULL DEFAULT (CURRENT_DATE),
    valid_until DATE,
    status VARCHAR(20) DEFAULT 'draft', -- 'draft', 'sent', 'accepted', 'converted', 'rejected'
    subtotal NUMERIC(18,2) DEFAULT 0.00,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    round_off NUMERIC(18,2) DEFAULT 0.00,
    total_amount NUMERIC(18,2) DEFAULT 0.00,
    notes TEXT,
    terms TEXT,
    created_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (business_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (party_id) REFERENCES parties(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS quotation_items (
    id VARCHAR(36) PRIMARY KEY,
    quotation_id VARCHAR(36) NOT NULL,
    item_id VARCHAR(36),
    description TEXT,
    quantity NUMERIC(18,4) DEFAULT 1.0000,
    unit_id VARCHAR(36),
    rate NUMERIC(18,4) DEFAULT 0.0000,
    discount_amount NUMERIC(18,2) DEFAULT 0.00,
    tax_rate NUMERIC(6,2) DEFAULT 0.00,
    tax_amount NUMERIC(18,2) DEFAULT 0.00,
    amount NUMERIC(18,2) DEFAULT 0.00,
    FOREIGN KEY (quotation_id) REFERENCES quotations(id) ON DELETE CASCADE,
    FOREIGN KEY (item_id) REFERENCES items(id) ON DELETE SET NULL,
    FOREIGN KEY (unit_id) REFERENCES units(id) ON DELETE SET NULL
);


-- ============================================================
-- 10. GST, DOCUMENT PREFIXES & SETTINGS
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

CREATE TABLE IF NOT EXISTS attachments (
    id VARCHAR(36) PRIMARY KEY,
    business_id VARCHAR(36) NOT NULL,
    entity_type VARCHAR(50) NOT NULL,
    entity_id VARCHAR(36) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    storage_path TEXT NOT NULL,
    mime_type VARCHAR(100),
    file_size BIGINT DEFAULT 0,
    uploaded_by VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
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
