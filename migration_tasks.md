# ACAS Migration Plan — COBOL System to Python/FastAPI + Next.js/React

## Phase 1: Project Infrastructure & Environment Setup (10 subtasks)
 - [X] **1.1** Initialize Git repository in project root with `.gitignore` for Python, Node.js, and environment files
 - [X] **1.2** Create project directory structure: `Migrated_App/` with backend (FastAPI), frontend (Next.js), database, and docs folders
 - [X] **1.3** Set up Python 3.11+ virtual environment and install core packages: FastAPI 0.104+, uvicorn, python-multipart, python-jose, passlib with bcrypt
 - [X] **1.4** Install database packages: SQLAlchemy 2.0+, psycopg2-binary, Alembic 1.12+, create `requirements.txt`
 - [X] **1.5** Create PostgreSQL 15+ database `acas_db` with connection pooling (pool_size=20, max_overflow=40)
 - [X] **1.6** Initialize Next.js 14+ frontend with TypeScript, Tailwind CSS, App Router, ESLint
 - [X] **1.7** Create environment configuration files for backend (.env) and frontend (.env.local) with database URLs, API keys, CORS settings
 - [X] **1.8** Create `docker-compose.yml` with PostgreSQL 15, backend (port 8000), frontend (port 3000) services
 - [X] **1.9** Configure structured logging with rotation (10MB files, 5 backups)
 - [X] **1.10** Install development tools: black, pylint, mypy for backend; eslint, prettier for frontend

## Phase 2: Database Schema - Core System & Configuration (8 subtasks)
 - [X] **2.1** Create `system_parameters` table (migrated from acas000/sys002): id (PK), parameter_key (unique), parameter_value, parameter_type, description, updated_at, updated_by (FK users)
 - [X] **2.2** Create `users` table: id (PK), username (unique), email (unique, indexed), password_hash, first_name, last_name, role (enum: admin/user/accountant/manager), is_active, created_at, updated_at
 - [X] **2.3** Create `user_sessions` table: id (PK), user_id (FK), session_token (unique, indexed), ip_address, user_agent, created_at, expires_at (indexed)
 - [X] **2.4** Create `audit_logs` table (migrated from auditLD/auditMT): id (PK), table_name (indexed), record_id, action (enum: create/update/delete), user_id (FK), old_values (JSON), new_values (JSON), timestamp (indexed); composite index on (table_name, record_id)
 - [X] **2.5** Create `system_settings` table: id (PK), setting_category, setting_key, setting_value (JSON), is_encrypted, created_at, updated_at; unique constraint on (setting_category, setting_key)
 - [X] **2.6** Create database indexes for users (email, username), audit_logs (table_name, timestamp), system_parameters (parameter_key)
 - [X] **2.7** Initialize Alembic for database migrations, create initial migration for system tables
 - [X] **2.8** Create seed data script: default admin user (bcrypt password hash, cost factor 12), system parameters (company_name, fiscal_year_start, default_currency='GBP', vat_rate=20.0, periods_per_year=13)

## Phase 3: Database Schema - General Ledger Module (12 subtasks)
- [X] **3.1** Create `gl_accounts` table (migrated from gl020-gl030): id (PK), account_code (unique, 4-6 digits), account_name, account_type (enum: asset/liability/equity/income/expense), parent_account_id (FK self-reference), level, is_active, is_header_account, created_at, updated_at
- [X] **3.2** Create `gl_periods` table: id (PK), period_name, period_start_date (indexed), period_end_date (indexed), fiscal_year, status (enum: open/closed/locked), created_at, closed_at, closed_by (FK users)
- [X] **3.3** Create `gl_batches` table (migrated from glbatchLD/glbatchMT): id (PK), batch_number (unique, indexed), batch_date (indexed), description, status (enum: draft/posted/void), total_debits (decimal 15,2), total_credits (decimal 15,2), created_by (FK users), created_at, posted_at, posted_by (FK users)
- [X] **3.4** Create `gl_journal_entries` table (migrated from gl050-gl051): id (PK), batch_id (FK), journal_number (unique, indexed), journal_date (indexed), period_id (FK), description, reference_number, source_module (enum: GL/SL/PL/ST/IRS), status, created_by (FK users), created_at
- [X] **3.5** Create `gl_journal_lines` table (migrated from gl060-gl072): id (PK), journal_entry_id (FK, indexed), line_number, account_id (FK gl_accounts, indexed), debit_amount (decimal 15,2), credit_amount (decimal 15,2), description, cost_center_id (FK), project_id (FK), created_at; check constraint for non-negative amounts
- [X] **3.6** Create `gl_account_balances` table: id (PK), account_id (FK, indexed), period_id (FK, indexed), opening_balance, debit_total, credit_total, closing_balance, updated_at; unique constraint on (account_id, period_id)
- [X] **3.7** Create `gl_budgets` table: id (PK), account_id (FK, indexed), period_id (FK, indexed), budget_amount (decimal 15,2), budget_type (enum: annual/monthly/quarterly), created_by (FK users), created_at, updated_at
- [X] **3.8** Create `gl_cost_centers` table: id (PK), cost_center_code (unique, indexed), cost_center_name, parent_id (FK self-reference), is_active, created_at, updated_at
- [X] **3.9** Create `gl_trial_balance` materialized view for performance: SELECT account_code, account_name, SUM(debit_amount) as debit_total, SUM(credit_amount) as credit_total, balance, period_id; unique index on (account_code, period_id)
- [X] **3.10** Create GL indexes: gl_accounts.account_code, gl_journal_entries.batch_id, gl_journal_lines (account_id, journal_entry_id), gl_account_balances (account_id, period_id)
- [X] **3.11** Create GL triggers using SQLAlchemy events: validate debit/credit balance on insert, update account balances automatically, enforce period closure rules
- [X] **3.12** Create GL stored procedures: post_gl_batch(batch_id), close_gl_period(period_id), calculate_trial_balance(period_id)

## Phase 4: Database Schema - Sales Ledger Module (15 subtasks)
 - [X] **4.1** Create `sl_customers` table (migrated from sl010-sl020): id (PK), customer_code (unique, indexed), customer_name, contact_person, email (indexed), phone, address fields (line1, line2, city, state, zip_code), country (default 'GB'), credit_limit (decimal 15,2), payment_terms_days (default 30), credit_status (enum: good/hold/blocked), is_active, created_at, updated_at
 - [X] **4.2** Create `sl_customer_contacts` table: id (PK), customer_id (FK, indexed), contact_name, contact_email, contact_phone, position, is_primary, created_at, updated_at
 - [X] **4.3** Create `sl_price_lists` table: id (PK), price_list_name (unique), description, effective_date (indexed), expiry_date, is_active, created_at, updated_at
 - [X] **4.4** Create `sl_customer_price_lists` table: id (PK), customer_id (FK, indexed), price_list_id (FK, indexed), priority, effective_date, created_at; unique constraint on (customer_id, price_list_id)
 - [X] **4.5** Create `sl_orders` table (migrated from sl050-sl080): id (PK), order_number (unique, indexed), customer_id (FK, indexed), order_date (indexed), required_date, status (enum: draft/confirmed/processing/shipped/completed/cancelled), subtotal (decimal 15,2), tax_amount, discount_amount, total_amount, created_by (FK users), created_at, updated_at
 - [X] **4.6** Create `sl_order_lines` table: id (PK), order_id (FK, indexed), line_number, product_id (FK, indexed), quantity (decimal 15,3), unit_price (decimal 15,4), discount_percent (decimal 5,2), discount_amount, tax_rate (decimal 5,2), tax_amount, line_total, created_at, updated_at
 - [X] **4.7** Create `sl_invoices` table (migrated from slinvoiceLD/slinvoiceMT, sl090-sl140): id (PK), invoice_number (unique, indexed), customer_id (FK, indexed), order_id (FK), invoice_date (indexed), due_date (indexed), period_id (FK gl_periods), status (enum: draft/posted/paid/partial/void), subtotal, tax_amount, discount_amount, total_amount, paid_amount, balance_due, gl_posted, posted_at, created_by (FK users), created_at, updated_at
 - [X] **4.8** Create `sl_invoice_lines` table: id (PK), invoice_id (FK, indexed), line_number, product_id (FK), description, quantity (decimal 15,3), unit_price (decimal 15,4), discount_percent, discount_amount, tax_rate, tax_amount, line_total, gl_account_id (FK), created_at
 - [X] **4.9** Create `sl_payments` table (migrated from sl160-sl200): id (PK), payment_number (unique, indexed), customer_id (FK, indexed), payment_date (indexed), payment_amount, payment_method (enum: cash/check/wire/credit_card/ach), reference_number, bank_account_id (FK), status, gl_posted, posted_at, created_by (FK users), created_at
 - [X] **4.10** Create `sl_payment_allocations` table: id (PK), payment_id (FK, indexed), invoice_id (FK, indexed), allocated_amount, allocation_date, created_at; check constraint for positive allocated_amount
 - [X] **4.11** Create `sl_delivery_notes` table (migrated from sldelinvnosLD/sldelinvnosMT): id (PK), delivery_number (unique, indexed), order_id (FK, indexed), customer_id (FK, indexed), delivery_date (indexed), carrier, tracking_number, status (enum: pending/shipped/delivered/returned), created_at, updated_at
 - [X] **4.12** Create `sl_delivery_lines` table: id (PK), delivery_note_id (FK, indexed), order_line_id (FK), product_id (FK), quantity_shipped (decimal 15,3), created_at
 - [X] **4.13** Create `sl_aging_buckets` materialized view: customer_id, customer_code, customer_name, current_amount (0-30 days), bucket_30 (31-60), bucket_60 (61-90), bucket_90 (90+), total_outstanding; unique index on customer_id
 - [X] **4.14** Create SL indexes: sl_customers (customer_code, customer_name), sl_invoices (customer_id, invoice_number, invoice_date), sl_payments.customer_id, sl_orders.customer_id, sl_invoice_lines.invoice_id
 - [X] **4.15** Create SL triggers: update customer balance on invoice/payment, validate credit limits on order creation (COBOL logic from sl050), auto-allocate payments to oldest invoices first

## Phase 5: Database Schema - Stock Control Module (12 subtasks)
- [ ] **5.1** Create `st_products` table (migrated from st000-st060, stockLD/stockMT): id (PK), product_code (unique, indexed, max 30 chars), product_name, description, product_category_id (FK, indexed), uom (unit of measure), reorder_level (decimal 15,3), reorder_quantity, minimum_stock, maximum_stock, is_active, created_at, updated_at
- [ ] **5.2** Create `st_product_categories` table: id (PK), category_code (unique, indexed), category_name, parent_category_id (FK self-reference), is_active, created_at, updated_at
- [ ] **5.3** Create `st_warehouses` table: id (PK), warehouse_code (unique, indexed), warehouse_name, address_line1, city, state, zip_code, is_active, created_at, updated_at
- [ ] **5.4** Create `st_locations` table: id (PK), warehouse_id (FK, indexed), location_code, location_name, location_type (enum: bin/shelf/pallet/bulk), is_active, created_at; unique constraint on (warehouse_id, location_code)
- [ ] **5.5** Create `st_inventory` table: id (PK), product_id (FK, indexed), warehouse_id (FK, indexed), location_id (FK), quantity_on_hand (decimal 15,3), quantity_allocated, quantity_available (computed: on_hand - allocated), quantity_on_order, last_counted_date, last_movement_date, updated_at; unique constraint on (product_id, warehouse_id, location_id)
- [ ] **5.6** Create `st_movements` table: id (PK), movement_number (unique, indexed), movement_date (indexed), movement_type (enum: receipt/issue/transfer/adjustment/return), product_id (FK, indexed), from_warehouse_id (FK), to_warehouse_id (FK), quantity (decimal 15,3), unit_cost (decimal 15,4), total_cost, reference_number, reference_type (enum: purchase_order/sales_order/adjustment/transfer), reference_id, created_by (FK users), created_at
- [ ] **5.7** Create `st_costing_methods` table: id (PK), product_id (FK, unique, indexed), costing_method (enum: FIFO/LIFO/average/standard), standard_cost (decimal 15,4), average_cost, last_purchase_cost, updated_at
- [ ] **5.8** Create `st_cost_layers` table for FIFO/LIFO: id (PK), product_id (FK, indexed), warehouse_id (FK, indexed), receipt_date (indexed), quantity, unit_cost, remaining_quantity, created_at; composite index on (product_id, receipt_date)
- [ ] **5.9** Create `st_stock_counts` table: id (PK), count_number (unique, indexed), count_date, warehouse_id (FK, indexed), status (enum: planned/in_progress/completed/cancelled), created_by (FK users), created_at, completed_at
- [ ] **5.10** Create `st_stock_count_lines` table: id (PK), stock_count_id (FK, indexed), product_id (FK, indexed), location_id (FK), system_quantity, counted_quantity, variance_quantity (computed: counted - system), variance_value, status, counted_by (FK users), counted_at
- [ ] **5.11** Create ST indexes: st_products (product_code, product_name), st_inventory (product_id, warehouse_id), st_movements (product_id, movement_date), st_cost_layers (product_id, receipt_date)
- [ ] **5.12** Create ST triggers: update inventory on movement (receipt increases, issue decreases), recalculate average cost on receipt, check stock availability on allocation, generate reorder alerts when quantity_on_hand <= reorder_level

## Phase 6: Database Schema - Purchase Ledger Module (10 subtasks)
- [ ] **6.1** Create `pl_suppliers` table: id (PK), supplier_code (unique, indexed), supplier_name, contact_person, email (indexed), phone, address fields, country, payment_terms_days (default 30), tax_id, is_active, created_at, updated_at
- [ ] **6.2** Create `pl_supplier_contacts` table: id (PK), supplier_id (FK, indexed), contact_name, contact_email, contact_phone, position, is_primary, created_at, updated_at
- [ ] **6.3** Create `pl_purchase_orders` table: id (PK), po_number (unique, indexed), supplier_id (FK, indexed), order_date (indexed), expected_delivery_date, status (enum: draft/approved/sent/partial/received/completed/cancelled), subtotal, tax_amount, total_amount, created_by (FK users), approved_by (FK users), created_at, approved_at, updated_at
- [ ] **6.4** Create `pl_purchase_order_lines` table: id (PK), po_id (FK, indexed), line_number, product_id (FK, indexed), description, quantity_ordered (decimal 15,3), quantity_received (default 0), unit_price (decimal 15,4), tax_rate, tax_amount, line_total, gl_account_id (FK), created_at, updated_at
- [ ] **6.5** Create `pl_goods_receipts` table: id (PK), receipt_number (unique, indexed), po_id (FK, indexed), supplier_id (FK, indexed), receipt_date (indexed), warehouse_id (FK), status (enum: pending/completed/returned), received_by (FK users), created_at
- [ ] **6.6** Create `pl_goods_receipt_lines` table: id (PK), receipt_id (FK, indexed), po_line_id (FK), product_id (FK), quantity_received, unit_cost, total_cost, location_id (FK st_locations), created_at
- [ ] **6.7** Create `pl_supplier_invoices` table: id (PK), invoice_number (unique, indexed), supplier_id (FK, indexed), po_id (FK), invoice_date (indexed), due_date (indexed), period_id (FK gl_periods), subtotal, tax_amount, total_amount, paid_amount, balance_due, status (enum: pending/approved/paid/partial/void), gl_posted, posted_at, created_by (FK users), approved_by (FK users), created_at
- [ ] **6.8** Create `pl_supplier_payments` table: id (PK), payment_number (unique, indexed), supplier_id (FK, indexed), payment_date (indexed), payment_amount, payment_method (enum: check/wire/ach/credit_card), reference_number, bank_account_id (FK), status, gl_posted, posted_at, created_by (FK users), created_at
- [ ] **6.9** Create `pl_payment_allocations` table: id (PK), payment_id (FK, indexed), invoice_id (FK pl_supplier_invoices, indexed), allocated_amount, allocation_date, created_at; check constraint for positive allocated_amount
- [ ] **6.10** Create PL indexes: pl_suppliers (supplier_code, supplier_name), pl_purchase_orders (po_number, supplier_id), pl_supplier_invoices (supplier_id, invoice_date), pl_supplier_payments.supplier_id

## Phase 7: Database Schema - IRS Nominal Ledger Module (8 subtasks)
- [ ] **7.1** Create `irs_transaction_types` table (migrated from irs000-irs060, acasirsub*): id (PK), type_code (unique, indexed), type_name, description, is_active, created_at, updated_at
- [ ] **7.2** Create `irs_transactions` table: id (PK), transaction_number (unique, indexed), transaction_date (indexed), transaction_type_id (FK, indexed), source_module, source_reference, customer_id (FK), supplier_id (FK), product_id (FK), gl_account_id (FK), debit_amount, credit_amount, description, status, created_by (FK users), created_at
- [ ] **7.3** Create `irs_transaction_details` table: id (PK), transaction_id (FK, indexed), detail_line_number, detail_type, detail_value (JSON), created_at
- [ ] **7.4** Create `irs_regulatory_reports` table: id (PK), report_type, report_period_start, report_period_end, report_status (enum: pending/generated/filed/accepted), generated_date, filed_date, report_data (JSON), created_by (FK users), created_at; composite index on (report_period_start, report_period_end)
- [ ] **7.5** Create `irs_tax_codes` table: id (PK), tax_code (unique, indexed), tax_name, tax_rate (decimal 5,2), tax_type (enum: sales_tax/vat/excise/withholding), gl_account_id (FK), is_active, effective_date, expiry_date, created_at, updated_at
- [ ] **7.6** Create `irs_tax_transactions` table: id (PK), transaction_id (FK, indexed), tax_code_id (FK, indexed), taxable_amount, tax_rate, tax_amount, created_at
- [ ] **7.7** Create IRS indexes: irs_transactions (transaction_number, transaction_date, source_module), irs_tax_transactions.tax_code_id, irs_tax_codes.tax_code
- [ ] **7.8** Create IRS triggers: auto-calculate tax amounts (tax_amount = taxable_amount * tax_rate / 100), generate audit trail for all IRS transactions, enforce compliance rules (transaction cannot have both debit and credit)

## Phase 8: Database Schema - Supporting Tables (10 subtasks)
- [ ] **8.1** Create `bank_accounts` table: id (PK), account_number (unique, indexed), bank_name, account_name, account_type (enum: checking/savings/credit_line), gl_account_id (FK), current_balance, is_active, created_at, updated_at
- [ ] **8.2** Create `currencies` table: id (PK), currency_code (unique 3-char, indexed), currency_name, symbol, decimal_places (default 2), is_active, created_at, updated_at
- [ ] **8.3** Create `exchange_rates` table: id (PK), from_currency_id (FK, indexed), to_currency_id (FK, indexed), rate_date (indexed), exchange_rate (decimal 12,6), created_at; unique constraint on (from_currency_id, to_currency_id, rate_date)
- [ ] **8.4** Create `document_types` table: id (PK), type_code (unique, indexed), type_name, description, required_fields (JSON), is_active, created_at
- [ ] **8.5** Create `documents` table: id (PK), document_type_id (FK, indexed), reference_type (enum: invoice/order/payment/receipt), reference_id, document_number, file_path, file_name, file_size, mime_type, uploaded_by (FK users), uploaded_at, created_at; composite index on (reference_type, reference_id)
- [ ] **8.6** Create `report_definitions` table: id (PK), report_name, report_category, report_query (SQL template), parameters_schema (JSON), output_format (enum: pdf/excel/csv/html), is_active, created_by (FK users), created_at, updated_at
- [ ] **8.7** Create `scheduled_jobs` table: id (PK), job_name, job_type (enum: report/backup/maintenance/notification), schedule_cron, last_run_at, next_run_at (indexed), status (enum: active/paused/failed), parameters (JSON), created_at, updated_at
- [ ] **8.8** Create `notifications` table: id (PK), user_id (FK, indexed), notification_type, title, message, link, is_read (indexed), created_at (indexed), read_at
- [ ] **8.9** Create `email_queue` table: id (PK), recipient_email, subject, body, attachments (JSON), status (enum: pending/sent/failed, indexed), attempts, error_message, created_at (indexed), sent_at
- [ ] **8.10** Create `dashboard_widgets` table: id (PK), user_id (FK, indexed), widget_type, widget_config (JSON), position_x, position_y, size_w, size_h, is_visible, created_at, updated_at

## Phase 9: Backend Core - FastAPI Application Setup (12 subtasks)
- [ ] **9.1** Create FastAPI application in `main.py` with CORS middleware (allow frontend origin with credentials), exception handlers, startup/shutdown events for database connection pool
- [ ] **9.2** Configure SQLAlchemy database session with connection pooling (pool_size=20, max_overflow=40, pool_pre_ping=True), session factory with autocommit=False, dependency injection function `get_db()`
- [ ] **9.3** Create base model classes: declarative base, TimestampMixin (created_at, updated_at), SoftDeleteMixin (is_deleted, deleted_at), to_dict() method for serialization
- [ ] **9.4** Import all SQLAlchemy models in `models/__init__.py`: User, GLAccount, SLCustomer, STProduct, PLSupplier, IRSTransaction, and all related tables
- [ ] **9.5** Create Pydantic schemas in `schemas/` directory: request/response models for all entities with validation rules matching COBOL business logic (field lengths, formats, ranges)
- [ ] **9.6** Implement authentication system: JWT token generation/validation (HS256 algorithm), password hashing with bcrypt (cost factor 12), login/logout endpoints, token expiration (24 hours)
- [ ] **9.7** Create authorization middleware: role-based access control (RBAC) with roles (admin/user/accountant/manager), permission decorators, user context injection from JWT claims
- [ ] **9.8** Implement error handling: custom exception classes (BusinessRuleException, ValidationException), global exception handler with standardized error response format (error, message, details)
- [ ] **9.9** Configure logging: structured logging with correlation IDs, log rotation (10MB, 5 backups), different log levels per environment (DEBUG for dev, INFO for prod)
- [ ] **9.10** Create API versioning structure: `/api/v1/` prefix, version middleware, deprecation warnings for old versions
- [ ] **9.11** Implement health check endpoints: `/health` (basic check), `/health/db` (database connection test), `/health/ready` (readiness for load balancers)
- [ ] **9.12** Configure API documentation: OpenAPI/Swagger UI at `/docs`, ReDoc at `/redoc`, custom descriptions with COBOL program references

## Phase 10: Backend Business Logic - Core Services (10 subtasks)
- [ ] **10.1** Create `BaseService` class with common CRUD operations (get_by_id, get_all, create, update, delete), transaction management, error handling
- [ ] **10.2** Implement `AuditService`: automatic audit trail logging for all database operations, track old/new values, user identification, timestamp recording
- [ ] **10.3** Implement `AuthenticationService`: user login/logout, token management, session handling, password reset workflows with email
- [ ] **10.4** Implement `UserService`: user CRUD operations, role management, permission assignment, user profile management
- [ ] **10.5** Implement `SystemParameterService`: configuration management with caching, parameter validation, dynamic parameter updates
- [ ] **10.6** Create validation framework: business rule validation engine, cross-entity validation, complex validation rules from COBOL programs (credit limits, account codes, dates)
- [ ] **10.7** Implement `NotificationService`: in-app notifications, email notifications with templates, notification scheduling
- [ ] **10.8** Implement `ReportService`: dynamic report generation from SQL templates, export to PDF/Excel/CSV, parameter validation
- [ ] **10.9** Implement `FileUploadService`: document upload/download, file validation (type, size), storage management (local or cloud)
- [ ] **10.10** Implement `BackgroundJobService`: task queue management with cron scheduling, job execution logging, failure handling and retry logic

## Phase 11: Backend Business Logic - General Ledger Services (15 subtasks)
- [ ] **11.1** Implement `GLAccountService` (migrated from gl020-gl030): chart of accounts management, account hierarchy (max 5 levels), account validation (4-6 digit codes), prevent circular references
- [ ] **11.2** Implement `GLPeriodService`: fiscal period management (13 periods per year), period opening/closing with validation, check no overlapping periods
- [ ] **11.3** Implement `GLBatchService` (migrated from glbatchLD/glbatchMT): batch creation/editing, batch number generation (format: GL{YEAR}{MONTH}{SEQ}), batch validation (must have entries, entries must balance)
- [ ] **11.4** Implement `GLJournalEntryService` (migrated from gl050-gl051): journal entry creation with multiple lines (minimum 2), debit/credit validation (must equal), journal approval workflow
- [ ] **11.5** Implement journal entry business rules: automatic debit/credit balancing (variance < 0.01), period validation (must be open), account validation (active, not header account), source module tracking
- [ ] **11.6** Implement `GLPostingService` (migrated from gl060-gl072, glpostingLD/glpostingMT): post batches to GL with transaction locking, update account balances (opening + debit - credit), prevent duplicate posting
- [ ] **11.7** Implement double-entry bookkeeping validation: ensure all entries balance (debits = credits), validate account types (warn on unusual postings), enforce posting rules (period open, batch approved)
- [ ] **11.8** Implement `GLReportingService` (migrated from gl080-gl090b): trial balance generation with drill-down, income statement (revenue - expenses), balance sheet (assets = liabilities + equity)
- [ ] **11.9** Implement trial balance calculation: real-time balance calculation for all active accounts, drill-down to journal entries, period comparison reports
- [ ] **11.10** Implement financial statement generation: P&L statement with configurable sections (revenue, expenses, EBITDA, EBIT, net income), balance sheet with current/fixed assets, cash flow statement
- [ ] **11.11** Implement `GLBudgetService`: budget creation/maintenance by account and period, budget vs actual comparison, variance analysis (amount and percent)
- [ ] **11.12** Implement period-end processing (migrated from gl100-gl105): validate all batches posted, verify trial balance, check subledgers reconciled, close period and open next
- [ ] **11.13** Implement year-end processing: close temporary accounts (revenue/expense) to retained earnings, carry forward permanent account balances (assets/liabilities/equity), generate audit reports
- [ ] **11.14** Implement `GLCostCenterService`: cost center management with hierarchy, cost allocation by percentage, departmental reporting
- [ ] **11.15** Create GL integration interfaces: receive postings from SL/PL/ST/IRS modules, validate integration postings (debits = credits, all accounts exist), reconciliation reports

## Phase 12: Backend Business Logic - Sales Ledger Services (18 subtasks)
- [ ] **12.1** Implement `SLCustomerService` (migrated from sl010-sl020): customer CRUD, credit limit management (validation on orders), customer status (good/hold/blocked)
- [ ] **12.2** Implement customer credit control logic: real-time credit limit checking (current balance + open orders + new order <= credit limit), automatic credit holds, credit status validation
- [ ] **12.3** Implement `SLCustomerContactService`: contact management, primary contact designation (only one per customer), contact history tracking
- [ ] **12.4** Implement `SLPriceListService`: price list management with effective dates, customer-specific pricing assignment, price list priorities
- [ ] **12.5** Implement pricing calculation engine: base price lookup from price lists, discount calculation (trade/volume/settlement hierarchy), customer-specific pricing, volume discounts
- [ ] **12.6** Implement `SLOrderService` (migrated from sl050-sl080): order creation/editing, order number generation, order workflow (draft → confirmed → processing → shipped → completed)
- [ ] **12.7** Implement order validation logic: customer validation (exists, active), credit checking (before confirmation), inventory availability check, pricing validation
- [ ] **12.8** Implement `SLInvoiceService` (migrated from slinvoiceLD/slinvoiceMT, sl090-sl140): invoice generation from orders, manual invoice entry, invoice number generation
- [ ] **12.9** Implement invoice generation logic: calculate line totals (quantity * unit_price - discount), apply discounts, calculate taxes (COBOL tax logic), update customer balance
- [ ] **12.10** Implement tax calculation engine (migrated from COBOL tax logic): multi-tax jurisdiction support, tax exemptions, tax rounding rules (round to 2 decimals), reverse tax calculation
- [ ] **12.11** Implement `SLPaymentService` (migrated from sl160-sl200): payment entry, payment methods (cash/check/wire/card/ACH), bank reconciliation
- [ ] **12.12** Implement payment allocation logic: automatic allocation to oldest invoices first (FIFO), manual allocation override, partial payments, over-payments (create credit), update invoice balance
- [ ] **12.13** Implement `SLDeliveryService` (migrated from sldelinvnosLD/sldelinvnosMT): delivery note creation from orders, shipment tracking (carrier, tracking number), delivery confirmation
- [ ] **12.14** Implement delivery workflow: generate delivery from order, update order status to shipped, trigger invoice generation on delivery confirmation
- [ ] **12.15** Implement `SLAgingService` (migrated from sl800-sl970): aging report generation (current/30/60/90+ buckets), customer aging analysis, collection priorities
- [ ] **12.16** Implement aging calculation: calculate days overdue (current_date - invoice_due_date), bucket allocation, customer credit score calculation
- [ ] **12.17** Implement `SLReportingService`: customer statements (transactions and balance), sales analysis (by customer/product/period), profitability reports, DSO (days sales outstanding) calculation
- [ ] **12.18** Implement SL to GL integration: automatic GL posting from invoices (DR: AR account, CR: revenue account + tax), payments (DR: bank account, CR: AR account), period-end reconciliation

## Phase 13: Backend Business Logic - Stock Control Services (14 subtasks)
- [ ] **13.1** Implement `STProductService` (migrated from st000-st060, stockLD/stockMT): product CRUD, product categories with hierarchy, product specifications
- [ ] **13.2** Implement product validation logic: unique product codes (max 30 chars), category validation (must exist), UOM validation, reorder level validation (>= 0)
- [ ] **13.3** Implement `STWarehouseService`: warehouse management, location management (bin/shelf/pallet/bulk), warehouse transfers
- [ ] **13.4** Implement `STInventoryService`: real-time inventory tracking, quantity on hand, quantity allocated (reserved for orders), quantity available calculation (on_hand - allocated)
- [ ] **13.5** Implement inventory allocation logic: reserve stock for confirmed orders, release allocations on order cancellation, allocation priorities (oldest orders first)
- [ ] **13.6** Implement `STMovementService`: record stock movements (receipt/issue/transfer/adjustment/return), movement validation, reference tracking (PO/SO/adjustment)
- [ ] **13.7** Implement stock movement validation: validate quantities (> 0), check inventory availability for issues, enforce movement rules (cannot issue more than available)
- [ ] **13.8** Implement `STCostingService` (migrated from COBOL costing logic): FIFO/LIFO/average/standard costing methods, cost layer management for FIFO/LIFO
- [ ] **13.9** Implement FIFO costing logic: create cost layers on receipt (date, quantity, unit_cost), consume oldest layers on issue, calculate COGS (cost of goods sold)
- [ ] **13.10** Implement average costing logic: recalculate average cost on each receipt ((total_value + receipt_value) / (total_qty + receipt_qty)), apply average cost to all issues
- [ ] **13.11** Implement `STStockCountService`: physical count management, cycle counting schedules, count variance analysis (system_qty vs counted_qty), adjustment posting
- [ ] **13.12** Implement reorder point logic: automatic reorder alerts when quantity_on_hand <= reorder_level, suggested purchase quantities, lead time calculations
- [ ] **13.13** Implement `STReportingService`: inventory valuation report (by costing method), stock movement analysis, slow-moving stock report (no movement in 90+ days), ABC analysis (value-based classification)
- [ ] **13.14** Implement ST to GL integration: post inventory movements to GL (receipt: DR inventory, CR AP/bank; issue: DR COGS, CR inventory), inventory valuation posting, reconciliation

## Phase 14: Backend Business Logic - Purchase Ledger Services (12 subtasks)
- [ ] **14.1** Implement `PLSupplierService`: supplier CRUD, supplier contacts, supplier payment terms, supplier performance tracking (on-time delivery, quality)
- [ ] **14.2** Implement `PLPurchaseOrderService`: PO creation/editing, PO number generation, PO approval workflow (multi-level based on amount), PO status management
- [ ] **14.3** Implement PO validation logic: supplier validation (exists, active), product validation, budget checking (optional), approval limits (amount-based routing)
- [ ] **14.4** Implement PO approval workflow: multi-level approval routing, approval notifications via email, approval history tracking, rejection handling
- [ ] **14.5** Implement `PLGoodsReceiptService`: goods receipt entry against PO, PO line matching, quality inspection recording, receipt posting to inventory
- [ ] **14.6** Implement three-way matching: match PO/Goods Receipt/Invoice quantities and amounts, variance detection (quantity/price differences), tolerance checking (e.g., 5% tolerance), exception handling
- [ ] **14.7** Implement `PLSupplierInvoiceService`: invoice entry, invoice matching to PO/GR, invoice approval workflow, invoice disputes
- [ ] **14.8** Implement invoice validation logic: validate amounts against PO (within tolerance), check receipt quantities, tax validation, duplicate detection (same invoice number)
- [ ] **14.9** Implement `PLPaymentService`: payment run generation (select invoices due), payment method selection, payment scheduling, payment remittance advice
- [ ] **14.10** Implement payment prioritization: payment terms-based priority (earliest due date first), early payment discounts calculation (e.g., 2/10 net 30), supplier importance ranking, cash flow management
- [ ] **14.11** Implement `PLReportingService`: AP aging report (0-30, 31-60, 61-90, 90+ buckets), payment forecasting (cash flow planning), supplier analysis, spend analysis
- [ ] **14.12** Implement PL to GL integration: post supplier invoices to GL (DR: expense/inventory, CR: AP account + tax), payments (DR: AP account, CR: bank account), accruals for received-not-invoiced

## Phase 15: Backend Business Logic - IRS Nominal Ledger Services (8 subtasks)
- [ ] **15.1** Implement `IRSTransactionService` (migrated from irs000-irs060, acasirsub*): detailed transaction recording, transaction type management, source module tracking
- [ ] **15.2** Implement IRS transaction validation: validate all required fields, enforce regulatory requirements (transaction must have either debit or credit, not both), audit trail creation
- [ ] **15.3** Implement `IRSTaxCodeService` (migrated from IRS tax logic): tax code management, tax rate management (with effective dates), tax jurisdiction mapping
- [ ] **15.4** Implement tax calculation engine: multi-jurisdictional tax calculation (combine multiple tax codes), tax exemption handling, tax rounding (round half up to 2 decimals), reverse charge mechanism
- [ ] **15.5** Implement `IRSRegulatoryReportService`: generate regulatory reports (VAT returns, tax returns), statutory filings, period selection, report data extraction
- [ ] **15.6** Implement regulatory report templates: report data extraction from transactions, formatting for submission, validation against rules, electronic filing format support
- [ ] **15.7** Implement `IRSAuditTrailService`: comprehensive audit logging (immutable records), audit report generation, compliance verification, retention management (7 years)
- [ ] **15.8** Implement IRS to GL integration: post tax transactions to GL (DR/CR tax liability accounts), tax payment tracking, reconciliation with returns

## Phase 16: Backend API - Authentication & System Endpoints (8 subtasks)
- [ ] **16.1** Create `POST /api/v1/auth/login`: authenticate user with email/password, verify password with bcrypt, generate JWT token (24h expiration), return token + user info
- [ ] **16.2** Create `POST /api/v1/auth/logout`: invalidate session token, optionally blacklist JWT token, clear user context
- [ ] **16.3** Create `POST /api/v1/auth/refresh`: refresh JWT token before expiration, maintain session continuity, validate existing token
- [ ] **16.4** Create `POST /api/v1/auth/password/reset`: initiate password reset workflow, generate reset token, send email with reset link
- [ ] **16.5** Create `POST /api/v1/auth/password/change`: change password with current password validation, update password hash
- [ ] **16.6** Create `GET /api/v1/users/me`: get current user profile from JWT claims, include permissions and preferences
- [ ] **16.7** Create `PUT /api/v1/users/me`: update user profile (first_name, last_name, phone, dateOfBirth), validate changes, return updated user
- [ ] **16.8** Create `GET /api/v1/system/parameters`: get system configuration parameters (admin only), return as key-value pairs

## Phase 17: Backend API - General Ledger Endpoints (20 subtasks)
- [ ] **17.1** Create `GET /api/v1/gl/accounts`: list GL accounts with filtering (account_type, is_active), pagination (skip, limit), sorting (account_code)
- [ ] **17.2** Create `GET /api/v1/gl/accounts/{id}`: get single GL account with current balances, account hierarchy (parent and children)
- [ ] **17.3** Create `POST /api/v1/gl/accounts`: create new GL account with validation (unique account_code, valid parent)
- [ ] **17.4** Create `PUT /api/v1/gl/accounts/{id}`: update GL account details (prevent if has transactions)
- [ ] **17.5** Create `DELETE /api/v1/gl/accounts/{id}`: soft delete GL account (only if no transactions)
- [ ] **17.6** Create `GET /api/v1/gl/periods`: list fiscal periods with status (open/closed/locked)
- [ ] **17.7** Create `POST /api/v1/gl/periods`: create new fiscal period with date validation (no overlaps)
- [ ] **17.8** Create `POST /api/v1/gl/periods/{id}/close`: close fiscal period with validation (all batches posted, trial balance)
- [ ] **17.9** Create `GET /api/v1/gl/batches`: list journal batches with filtering (status, period_id, date_range)
- [ ] **17.10** Create `GET /api/v1/gl/batches/{id}`: get batch with all journal entries and lines
- [ ] **17.11** Create `POST /api/v1/gl/batches`: create new batch (status=draft)
- [ ] **17.12** Create `PUT /api/v1/gl/batches/{id}`: update batch (only if not posted)
- [ ] **17.13** Create `POST /api/v1/gl/batches/{id}/post`: post batch to GL, update account balances, validate entries balance
- [ ] **17.14** Create `GET /api/v1/gl/journal-entries`: list journal entries with filtering (batch_id, period_id, account_id)
- [ ] **17.15** Create `POST /api/v1/gl/journal-entries`: create journal entry with lines (minimum 2, must balance)
- [ ] **17.16** Create `GET /api/v1/gl/reports/trial-balance`: generate trial balance for period with option for as_of_date
- [ ] **17.17** Create `GET /api/v1/gl/reports/income-statement`: generate P&L statement with optional comparison period
- [ ] **17.18** Create `GET /api/v1/gl/reports/balance-sheet`: generate balance sheet for period
- [ ] **17.19** Create `GET /api/v1/gl/reports/account-ledger`: get account ledger detail with drill-down to transactions
- [ ] **17.20** Create `POST /api/v1/gl/periods/{id}/year-end`: execute year-end closing procedures (close temporary accounts, carry forward balances)

## Phase 18: Backend API - Sales Ledger Endpoints (25 subtasks)
- [ ] **18.1** Create `GET /api/v1/sl/customers`: list customers with filtering (credit_status, is_active), search (name, code), pagination
- [ ] **18.2** Create `GET /api/v1/sl/customers/{id}`: get customer details with contacts, current balance, aging summary
- [ ] **18.3** Create `POST /api/v1/sl/customers`: create new customer with credit limit validation
- [ ] **18.4** Create `PUT /api/v1/sl/customers/{id}`: update customer details
- [ ] **18.5** Create `PUT /api/v1/sl/customers/{id}/credit-status`: update customer credit status (good/hold/blocked)
- [ ] **18.6** Create `GET /api/v1/sl/customers/{id}/balance`: get customer balance and aging detail (current/30/60/90+ buckets)
- [ ] **18.7** Create `GET /api/v1/sl/orders`: list sales orders with filtering (customer_id, status, date_range)
- [ ] **18.8** Create `GET /api/v1/sl/orders/{id}`: get order details with lines and status history
- [ ] **18.9** Create `POST /api/v1/sl/orders`: create new sales order with validation (customer credit, inventory availability)
- [ ] **18.10** Create `PUT /api/v1/sl/orders/{id}`: update order (only if not confirmed)
- [ ] **18.11** Create `POST /api/v1/sl/orders/{id}/confirm`: confirm order, allocate inventory, check credit limit
- [ ] **18.12** Create `POST /api/v1/sl/orders/{id}/cancel`: cancel order, release inventory allocations
- [ ] **18.13** Create `GET /api/v1/sl/invoices`: list invoices with filtering (customer_id, status, date_range)
- [ ] **18.14** Create `GET /api/v1/sl/invoices/{id}`: get invoice details with lines and payment allocations
- [ ] **18.15** Create `POST /api/v1/sl/invoices`: create invoice (manual entry or generate from order)
- [ ] **18.16** Create `POST /api/v1/sl/invoices/{id}/post`: post invoice to GL, update customer balance
- [ ] **18.17** Create `POST /api/v1/sl/invoices/{id}/void`: void invoice with validation (no payments allocated)
- [ ] **18.18** Create `GET /api/v1/sl/payments`: list customer payments with filtering
- [ ] **18.19** Create `POST /api/v1/sl/payments`: record customer payment with payment method
- [ ] **18.20** Create `POST /api/v1/sl/payments/{id}/allocate`: allocate payment to invoices (auto or manual)
- [ ] **18.21** Create `GET /api/v1/sl/delivery-notes`: list delivery notes with filtering
- [ ] **18.22** Create `POST /api/v1/sl/delivery-notes`: create delivery note from order
- [ ] **18.23** Create `GET /api/v1/sl/reports/aging`: generate customer aging report with drill-down
- [ ] **18.24** Create `GET /api/v1/sl/reports/customer-statement`: generate customer statement for date range
- [ ] **18.25** Create `GET /api/v1/sl/reports/sales-analysis`: sales analysis by customer/product/period with charts

## Phase 19: Backend API - Stock Control Endpoints (18 subtasks)
- [ ] **19.1** Create `GET /api/v1/st/products`: list products with filtering (category_id, is_active), search (name, code)
- [ ] **19.2** Create `GET /api/v1/st/products/{id}`: get product details with inventory levels by warehouse
- [ ] **19.3** Create `POST /api/v1/st/products`: create new product with validation (unique code)
- [ ] **19.4** Create `PUT /api/v1/st/products/{id}`: update product details
- [ ] **19.5** Create `GET /api/v1/st/inventory`: get inventory levels with filtering (product_id, warehouse_id)
- [ ] **19.6** Create `GET /api/v1/st/inventory/availability`: check product availability for order (product_id, quantity, warehouse_id)
- [ ] **19.7** Create `POST /api/v1/st/inventory/allocate`: allocate inventory for order
- [ ] **19.8** Create `POST /api/v1/st/inventory/release`: release inventory allocation
- [ ] **19.9** Create `GET /api/v1/st/movements`: list stock movements with filtering (product_id, movement_type, date_range)
- [ ] **19.10** Create `POST /api/v1/st/movements/receipt`: record stock receipt (from PO)
- [ ] **19.11** Create `POST /api/v1/st/movements/issue`: record stock issue (for SO)
- [ ] **19.12** Create `POST /api/v1/st/movements/transfer`: record warehouse transfer
- [ ] **19.13** Create `POST /api/v1/st/movements/adjustment`: record inventory adjustment (with reason)
- [ ] **19.14** Create `GET /api/v1/st/stock-counts`: list stock counts with filtering
- [ ] **19.15** Create `POST /api/v1/st/stock-counts`: create new stock count (select warehouse, products)
- [ ] **19.16** Create `PUT /api/v1/st/stock-counts/{id}/lines`: record count quantities for count lines
- [ ] **19.17** Create `POST /api/v1/st/stock-counts/{id}/complete`: complete count, post adjustments for variances
- [ ] **19.18** Create `GET /api/v1/st/reports/valuation`: inventory valuation report by costing method

## Phase 20: Backend API - Purchase Ledger Endpoints (20 subtasks)
- [ ] **20.1** Create `GET /api/v1/pl/suppliers`: list suppliers with filtering (is_active), search (name, code)
- [ ] **20.2** Create `GET /api/v1/pl/suppliers/{id}`: get supplier details with contacts and current balance
- [ ] **20.3** Create `POST /api/v1/pl/suppliers`: create new supplier
- [ ] **20.4** Create `PUT /api/v1/pl/suppliers/{id}`: update supplier details
- [ ] **20.5** Create `GET /api/v1/pl/purchase-orders`: list purchase orders with filtering
- [ ] **20.6** Create `GET /api/v1/pl/purchase-orders/{id}`: get PO details with lines and receipt history
- [ ] **20.7** Create `POST /api/v1/pl/purchase-orders`: create new purchase order
- [ ] **20.8** Create `PUT /api/v1/pl/purchase-orders/{id}`: update PO (only if not approved)
- [ ] **20.9** Create `POST /api/v1/pl/purchase-orders/{id}/approve`: approve PO (multi-level approval)
- [ ] **20.10** Create `POST /api/v1/pl/purchase-orders/{id}/send`: send PO to supplier via email
- [ ] **20.11** Create `GET /api/v1/pl/goods-receipts`: list goods receipts with filtering
- [ ] **20.12** Create `POST /api/v1/pl/goods-receipts`: record goods receipt against PO
- [ ] **20.13** Create `GET /api/v1/pl/supplier-invoices`: list supplier invoices with filtering
- [ ] **20.14** Create `GET /api/v1/pl/supplier-invoices/{id}`: get invoice with three-way matching details
- [ ] **20.15** Create `POST /api/v1/pl/supplier-invoices`: create supplier invoice with PO/GR matching
- [ ] **20.16** Create `POST /api/v1/pl/supplier-invoices/{id}/approve`: approve invoice for payment
- [ ] **20.17** Create `GET /api/v1/pl/payments`: list supplier payments with filtering
- [ ] **20.18** Create `POST /api/v1/pl/payments/run`: generate payment run (select invoices due, apply early payment discounts)
- [ ] **20.19** Create `POST /api/v1/pl/payments`: execute payment to supplier
- [ ] **20.20** Create `GET /api/v1/pl/reports/aging`: generate supplier aging report

## Phase 21: Backend API - IRS Endpoints (8 subtasks)
- [ ] **21.1** Create `GET /api/v1/irs/transactions`: list IRS transactions with filtering (transaction_type, source_module, date_range)
- [ ] **21.2** Create `GET /api/v1/irs/transactions/{id}`: get transaction details with tax breakdown
- [ ] **21.3** Create `POST /api/v1/irs/transactions`: create IRS transaction with tax calculation
- [ ] **21.4** Create `GET /api/v1/irs/tax-codes`: list tax codes with filtering (tax_type, is_active)
- [ ] **21.5** Create `POST /api/v1/irs/tax-codes`: create/update tax code with effective dates
- [ ] **21.6** Create `GET /api/v1/irs/reports/regulatory`: list available regulatory reports (VAT return, tax return)
- [ ] **21.7** Create `POST /api/v1/irs/reports/regulatory/{type}/generate`: generate regulatory report for period
- [ ] **21.8** Create `GET /api/v1/irs/audit-trail`: query audit trail with advanced filtering (user, date_range, table_name, action)

## Phase 22: Frontend Foundation - Next.js Setup (12 subtasks)
- [ ] **22.1** Create Next.js 14 project structure with App Router, TypeScript, Tailwind CSS
- [ ] **22.2** Configure Tailwind CSS with custom theme: colors (primary, secondary, accent matching company branding), typography, spacing
- [ ] **22.3** Install UI components: shadcn/ui with Radix UI primitives (Button, Input, Select, Table, Modal, Toast, Card)
- [ ] **22.4** Create API client in `lib/api-client.ts`: axios with base URL, interceptors for auth token injection, error handling (401 → logout)
- [ ] **22.5** Configure authentication: token storage in localStorage, token refresh logic, auth context provider with isAuthenticated state
- [ ] **22.6** Create route middleware in `middleware.ts`: protect routes (/dashboard, /gl, /sl, /pl, /st, /irs, /admin), redirect to /login if not authenticated
- [ ] **22.7** Set up React Query: configure query client with caching (staleTime: 5 minutes, cacheTime: 10 minutes), default options
- [ ] **22.8** Create layout components: `app/layout.tsx` with providers, `app/(dashboard)/layout.tsx` with sidebar navigation
- [ ] **22.9** Create navigation component: sidebar with module menu (General Ledger, Sales Ledger, Purchase Ledger, Stock Control, IRS), user menu (profile, logout), notifications badge
- [ ] **22.10** Create common UI components: Button (variants: primary/secondary/danger), Input with validation, Select, Table with sorting/pagination, Modal, Toast for notifications, Loading spinner, ErrorBoundary
- [ ] **22.11** Configure form library: react-hook-form with Zod validation schemas matching backend Pydantic models
- [ ] **22.12** Set up error handling: global error boundary, API error handler with user-friendly messages, form validation errors

## Phase 23: Frontend - Authentication & Dashboard (6 subtasks)
- [ ] **23.1** Create login page `app/login/page.tsx`: form with email/password, validation, error handling, remember me option, redirect to dashboard on success
- [ ] **23.2** Create password reset flow: request reset page (enter email), reset token page (enter new password), success confirmation
- [ ] **23.3** Create main dashboard `app/(dashboard)/page.tsx`: key metrics widgets (GL summary, AR/AP aging totals, inventory value, low stock alerts)
- [ ] **23.4** Create dashboard widgets: revenue chart (last 12 months), outstanding receivables by aging bucket, payables due next 30 days, low stock alerts list
- [ ] **23.5** Create user profile page `app/(dashboard)/profile/page.tsx`: profile edit form (first_name, last_name, phone), password change, preferences
- [ ] **23.6** Create notification center: notification dropdown, mark as read, notification list page, notification preferences

## Phase 24: Frontend - General Ledger Pages (15 subtasks)
- [ ] **24.1** Create GL module layout `app/(dashboard)/gl/layout.tsx` with GL-specific navigation (Accounts, Batches, Periods, Reports)
- [ ] **24.2** Create chart of accounts page `app/(dashboard)/gl/accounts/page.tsx`: tree view with hierarchy, search/filter, add/edit/delete actions
- [ ] **24.3** Create account detail page `app/(dashboard)/gl/accounts/[id]/page.tsx`: account info, current balances by period, transaction history
- [ ] **24.4** Create account form component: modal or page for creating/editing accounts, parent account selection (tree picker), account type, validation
- [ ] **24.5** Create fiscal periods page `app/(dashboard)/gl/periods/page.tsx`: list periods with status, add period, close period action
- [ ] **24.6** Create journal batches list `app/(dashboard)/gl/batches/page.tsx`: filter by status/period/date, search by batch number, post batch action
- [ ] **24.7** Create batch detail page `app/(dashboard)/gl/batches/[id]/page.tsx`: batch header, list of journal entries, validation status, post/edit actions
- [ ] **24.8** Create batch creation page `app/(dashboard)/gl/batches/new/page.tsx`: batch header form, add journal entries, validate before save
- [ ] **24.9** Create journal entry form component: add multiple lines (minimum 2), account selection (searchable dropdown), debit/credit inputs, description, real-time balance validation
- [ ] **24.10** Create trial balance report `app/(dashboard)/gl/reports/trial-balance/page.tsx`: period selection, drill-down to account ledger, export to PDF/Excel
- [ ] **24.11** Create income statement `app/(dashboard)/gl/reports/income-statement/page.tsx`: period selection, comparison period option, section breakdown (revenue, expenses, net income)
- [ ] **24.12** Create balance sheet `app/(dashboard)/gl/reports/balance-sheet/page.tsx`: period selection, section breakdown (assets, liabilities, equity)
- [ ] **24.13** Create account ledger `app/(dashboard)/gl/reports/account-ledger/page.tsx`: account selection, date range, transaction detail with drill-down to journal entries
- [ ] **24.14** Create budget management `app/(dashboard)/gl/budgets/page.tsx`: budget entry by account and period, budget vs actual comparison, variance analysis
- [ ] **24.15** Create GL dashboard: summary cards (total assets, liabilities, equity, net income YTD), pending batches count, period status, key GL metrics

## Phase 25: Frontend - Sales Ledger Pages (20 subtasks)
- [ ] **25.1** Create SL module layout `app/(dashboard)/sl/layout.tsx` with SL navigation (Customers, Orders, Invoices, Payments, Deliveries, Reports)
- [ ] **25.2** Create customers list `app/(dashboard)/sl/customers/page.tsx`: search by name/code, filter by credit_status, credit status indicators (good/hold/blocked)
- [ ] **25.3** Create customer detail `app/(dashboard)/sl/customers/[id]/page.tsx`: tabs for details, orders, invoices, payments, aging, contacts
- [ ] **25.4** Create customer form: modal for add/edit customer, contacts section (add multiple), credit limit input, payment terms
- [ ] **25.5** Create sales orders list `app/(dashboard)/sl/orders/page.tsx`: filter by status/customer/date, search, batch actions (confirm, cancel)
- [ ] **25.6** Create order detail `app/(dashboard)/sl/orders/[id]/page.tsx`: order header, lines table, status history, actions (confirm, cancel, create delivery)
- [ ] **25.7** Create order form `app/(dashboard)/sl/orders/new/page.tsx`: customer selection (searchable), product search with autocomplete, line entry table, real-time total calculation
- [ ] **25.8** Create order line component: product autocomplete with stock availability display, quantity input, unit price (from price list), discount input, tax selection, line total (auto-calculated)
- [ ] **25.9** Create invoices list `app/(dashboard)/sl/invoices/page.tsx`: filter by status/customer/date, post to GL batch action
- [ ] **25.10** Create invoice detail `app/(dashboard)/sl/invoices/[id]/page.tsx`: invoice header and lines, payment allocations, PDF preview, print button, post to GL action
- [ ] **25.11** Create invoice form: generate from order (order selection) or manual entry, tax calculation, validation
- [ ] **25.12** Create payments list `app/(dashboard)/sl/payments/page.tsx`: filter by customer/date/payment_method
- [ ] **25.13** Create payment entry form `app/(dashboard)/sl/payments/new/page.tsx`: customer selection, amount input, payment method, reference number, allocation interface
- [ ] **25.14** Create payment allocation component: list customer's open invoices with amounts, allocate payment amount to invoices, handle overpayment (create credit)
- [ ] **25.15** Create delivery notes list `app/(dashboard)/sl/deliveries/page.tsx`: filter by order/customer/date/status
- [ ] **25.16** Create delivery form: generate from order, carrier and tracking number input, update delivery status, trigger invoice on confirmation
- [ ] **25.17** Create aging report `app/(dashboard)/sl/reports/aging/page.tsx`: display aging buckets (current/30/60/90+), drill-down to invoices, export to Excel
- [ ] **25.18** Create customer statement `app/(dashboard)/sl/reports/statement/page.tsx`: customer selection, date range, display transactions and balance, PDF export
- [ ] **25.19** Create sales analysis `app/(dashboard)/sl/reports/sales-analysis/page.tsx`: filters (customer/product/period), charts (revenue trend, top customers), export
- [ ] **25.20** Create SL dashboard: AR summary (total outstanding, current, overdue), recent orders, recent invoices, top customers by revenue

## Phase 26: Frontend - Stock Control Pages (15 subtasks)
- [ ] **26.1** Create ST module layout `app/(dashboard)/st/layout.tsx` with stock navigation (Products, Inventory, Movements, Counts, Reports)
- [ ] **26.2** Create products list `app/(dashboard)/st/products/page.tsx`: search by name/code, filter by category, stock level indicators (low/out of stock)
- [ ] **26.3** Create product detail `app/(dashboard)/st/products/[id]/page.tsx`: product info, inventory by warehouse (on_hand, allocated, available), movement history
- [ ] **26.4** Create product form: modal for add/edit product, category selection, UOM, reorder points (reorder_level, reorder_quantity), costing method
- [ ] **26.5** Create inventory dashboard `app/(dashboard)/st/page.tsx`: total inventory value, low stock alerts, reorder suggestions, recent movements
- [ ] **26.6** Create inventory by warehouse `app/(dashboard)/st/inventory/page.tsx`: filter by warehouse/product/category, display on_hand, allocated, available quantities
- [ ] **26.7** Create stock movements list `app/(dashboard)/st/movements/page.tsx`: filter by type/product/date, search by reference number
- [ ] **26.8** Create stock receipt form `app/(dashboard)/st/movements/receipt/page.tsx`: product selection, warehouse and location, quantity, unit cost, PO reference
- [ ] **26.9** Create stock issue form `app/(dashboard)/st/movements/issue/page.tsx`: product selection, quantity validation (cannot exceed available), SO reference
- [ ] **26.10** Create stock transfer form `app/(dashboard)/st/movements/transfer/page.tsx`: product selection, from/to warehouse, quantity
- [ ] **26.11** Create stock adjustment form `app/(dashboard)/st/movements/adjustment/page.tsx`: product selection, adjustment quantity (positive/negative), reason codes
- [ ] **26.12** Create stock counts list `app/(dashboard)/st/counts/page.tsx`: filter by status/warehouse, create new count button
- [ ] **26.13** Create stock count form `app/(dashboard)/st/counts/[id]/page.tsx`: count lines table (product, location, system_qty, counted_qty, variance), complete count action
- [ ] **26.14** Create valuation report `app/(dashboard)/st/reports/valuation/page.tsx`: costing method selection (FIFO/LIFO/average), warehouse filter, total valuation, export
- [ ] **26.15** Create movement analysis `app/(dashboard)/st/reports/movements/page.tsx`: date range, movement type filter, charts (receipts vs issues), ABC analysis

## Phase 27: Frontend - Purchase Ledger Pages (15 subtasks)
- [ ] **27.1** Create PL module layout `app/(dashboard)/pl/layout.tsx` with purchase navigation (Suppliers, Purchase Orders, Receipts, Invoices, Payments, Reports)
- [ ] **27.2** Create suppliers list `app/(dashboard)/pl/suppliers/page.tsx`: search by name/code, filter by is_active
- [ ] **27.3** Create supplier detail `app/(dashboard)/pl/suppliers/[id]/page.tsx`: tabs for details, POs, invoices, payments, contacts
- [ ] **27.4** Create supplier form: modal for add/edit supplier, contacts section, payment terms, tax ID
- [ ] **27.5** Create purchase orders list `app/(dashboard)/pl/orders/page.tsx`: filter by status/supplier/date, approve batch action
- [ ] **27.6** Create PO detail `app/(dashboard)/pl/orders/[id]/page.tsx`: PO header and lines, receipt history, approval workflow status, actions (approve, send)
- [ ] **27.7** Create PO form `app/(dashboard)/pl/orders/new/page.tsx`: supplier selection, product search, line entry, approval routing (based on amount)
- [ ] **27.8** Create goods receipts list `app/(dashboard)/pl/receipts/page.tsx`: filter by PO/supplier/date
- [ ] **27.9** Create goods receipt form `app/(dashboard)/pl/receipts/new/page.tsx`: PO selection, received quantities per line, warehouse and location selection
- [ ] **27.10** Create supplier invoices list `app/(dashboard)/pl/invoices/page.tsx`: filter by status/supplier/date, matching status indicators
- [ ] **27.11** Create supplier invoice form `app/(dashboard)/pl/invoices/new/page.tsx`: supplier and PO selection, three-way matching display (PO qty, GR qty, invoice qty), variance alerts
- [ ] **27.12** Create payment run page `app/(dashboard)/pl/payments/run/page.tsx`: selection criteria (due_date, supplier, payment_method), invoice list with selection, preview total, execute payment run
- [ ] **27.13** Create payments list `app/(dashboard)/pl/payments/page.tsx`: filter by supplier/date/payment_method
- [ ] **27.14** Create AP aging report `app/(dashboard)/pl/reports/aging/page.tsx`: aging buckets, drill-down to invoices, export
- [ ] **27.15** Create PL dashboard: AP summary (total outstanding, due next 30 days), pending approvals (POs and invoices), recent POs, spend analysis

## Phase 28: Frontend - IRS Module Pages (8 subtasks)
- [ ] **28.1** Create IRS module layout `app/(dashboard)/irs/layout.tsx` with IRS navigation (Transactions, Tax Codes, Reports, Audit Trail)
- [ ] **28.2** Create transactions list `app/(dashboard)/irs/transactions/page.tsx`: filter by transaction_type/source_module/date, search by transaction_number
- [ ] **28.3** Create transaction detail `app/(dashboard)/irs/transactions/[id]/page.tsx`: transaction info, tax breakdown, source reference link, audit trail
- [ ] **28.4** Create tax codes management `app/(dashboard)/irs/tax-codes/page.tsx`: list tax codes with rates, add/edit/deactivate, effective dates
- [ ] **28.5** Create regulatory reports list `app/(dashboard)/irs/reports/page.tsx`: report types (VAT return, tax return), period selection, generation status
- [ ] **28.6** Create report generation page `app/(dashboard)/irs/reports/generate/page.tsx`: report type selection, parameters input, preview, export to filing format
- [ ] **28.7** Create audit trail viewer `app/(dashboard)/irs/audit/page.tsx`: advanced filtering (user, table_name, action, date_range), export capabilities
- [ ] **28.8** Create IRS dashboard: tax liability summary (current period), pending filings, recent transactions, audit alerts

## Phase 29: Frontend - Reporting & Analytics (10 subtasks)
- [ ] **29.1** Create reports center `app/(dashboard)/reports/page.tsx`: categorized report list (GL, SL, PL, ST, IRS), favorite reports, recent reports
- [ ] **29.2** Create report parameter form component: dynamic form based on report definition (date ranges, entity selectors, filters), validation
- [ ] **29.3** Create report viewer component: display report results in table/chart format, pagination, sorting, drill-down capabilities
- [ ] **29.4** Create PDF export functionality: convert report to PDF using jsPDF or backend service, company logo/header, page numbers
- [ ] **29.5** Create Excel export functionality: export report data to Excel with formatting, multiple sheets for complex reports
- [ ] **29.6** Create custom report builder `app/(dashboard)/reports/custom/page.tsx`: visual query builder interface, table/column selection, filters, sorting
- [ ] **29.7** Create scheduled reports `app/(dashboard)/reports/scheduled/page.tsx`: create schedule (cron expression), recipients (email list), report parameters
- [ ] **29.8** Create analytics dashboard `app/(dashboard)/analytics/page.tsx`: interactive charts (revenue trend, expense breakdown, cash flow), date range selector
- [ ] **29.9** Create KPI dashboard: configurable KPI widgets (total revenue, gross profit margin, AR turnover, AP turnover, inventory turnover), trends, comparisons, alerts
- [ ] **29.10** Create chart components using recharts: line chart (trends), bar chart (comparisons), pie chart (breakdowns), area chart (cumulative)

## Phase 30: Frontend - System Administration (8 subtasks)
- [ ] **30.1** Create admin layout `app/(dashboard)/admin/layout.tsx` with admin-only access (redirect if not admin role)
- [ ] **30.2** Create user management `app/(dashboard)/admin/users/page.tsx`: list users with roles, add/edit/deactivate, password reset
- [ ] **30.3** Create role management `app/(dashboard)/admin/roles/page.tsx`: define roles, permissions matrix (module-level and feature-level)
- [ ] **30.4** Create system parameters `app/(dashboard)/admin/settings/page.tsx`: category tabs (company, financial, system), edit inline, validation
- [ ] **30.5** Create audit log viewer `app/(dashboard)/admin/audit/page.tsx`: filter by user/table/date, view old/new values, export
- [ ] **30.6** Create job scheduler `app/(dashboard)/admin/jobs/page.tsx`: list scheduled jobs with next run time, job status, manual trigger, view logs
- [ ] **30.7** Create backup management `app/(dashboard)/admin/backup/page.tsx`: trigger backup, backup schedule configuration, restore from backup (with confirmation)
- [ ] **30.8** Create system health monitor `app/(dashboard)/admin/health/page.tsx`: API health status, database connection status, job queue status, error logs

## Phase 31: Testing Infrastructure (15 subtasks)
- [ ] **31.1** Set up pytest for backend: install pytest, pytest-asyncio, pytest-cov, pytest-mock
- [ ] **31.2** Create test database configuration: separate test database `acas_test_db`, fixtures for common test data (users, accounts, customers)
- [ ] **31.3** Create backend unit tests: test all service classes (GLAccountService, SLCustomerService, etc.), business logic validation, COBOL calculation validation (tax, discount, credit limit)
- [ ] **31.4** Create backend integration tests: test API endpoints with real database, test authentication flow, test CRUD operations
- [ ] **31.5** Create test fixtures: sample data for customers (50+), products (200+), orders (100+), invoices (100+), GL accounts (100+ with hierarchy)
- [ ] **31.6** Mock external services: email service (SMTP), file storage, external APIs
- [ ] **31.7** Set up Jest for frontend: install jest, @testing-library/react, @testing-library/user-event, @testing-library/jest-dom
- [ ] **31.8** Create frontend unit tests: test components (forms, tables, modals), hooks (useAuth, useApi), utilities, validation functions
- [ ] **31.9** Create frontend integration tests: test user flows (login → dashboard, create order → invoice → payment), form submissions with validation, API interactions with mocked responses
- [ ] **31.10** Set up Playwright for E2E testing: install playwright, configure browsers (chromium, firefox, webkit)
- [ ] **31.11** Create E2E test scenarios: critical business flows (order-to-cash: order → delivery → invoice → payment → GL posting; procure-to-pay: PO → receipt → invoice → payment → GL posting; period-end: close period → generate reports)
- [ ] **31.12** Create test data generators: scripts to generate realistic test data matching COBOL data structures and business rules
- [ ] **31.13** Set up CI/CD pipeline: GitHub Actions or GitLab CI with stages (lint, test, build), run tests on push/PR
- [ ] **31.14** Configure code coverage: generate coverage reports (HTML, XML), set minimum coverage thresholds (backend: 80%+, frontend: 70%+), fail build if below threshold
- [ ] **31.15** Create regression test suite: comprehensive tests for all migrated COBOL business logic (267 programs), compare results with COBOL output

## Phase 32: Data Migration (10 subtasks)
- [ ] **32.1** Analyze COBOL file structures: extract field definitions from all 267 COBOL programs, data types (COMP-3, PIC X, PIC 9), lengths
- [ ] **32.2** Create data mapping document: map COBOL fields to PostgreSQL columns, document transformations (COMP-3 to integer, PIC X to varchar), special handling (dates, decimals)
- [ ] **32.3** Create data extraction scripts: Python scripts to read COBOL data files (VSAM indexed files, flat files), handle EBCDIC to ASCII conversion
- [ ] **32.4** Implement data transformation logic: convert COBOL data types to PostgreSQL types, handle special characters, validate business rules during transformation
- [ ] **32.5** Create data validation scripts: verify data integrity (foreign keys, unique constraints), check business rule compliance (credit limits, balances), report exceptions
- [ ] **32.6** Perform data quality analysis: identify duplicates (merge strategy), missing data (default values), invalid values (data cleansing rules), data cleansing
- [ ] **32.7** Create migration scripts: Alembic migrations for data import with batching (1000 records per batch), error handling (log errors, continue), progress tracking
- [ ] **32.8** Set up staging environment: isolated database for testing migration, identical schema to production
- [ ] **32.9** Execute trial migrations: multiple trial runs (at least 3), measure timing (target: < 4 hours for full migration), identify issues, optimize performance (indexing, bulk inserts)
- [ ] **32.10** Create rollback procedures: backup strategies (full database backup before migration), rollback scripts (restore from backup), data verification procedures (row counts, totals)

## Phase 33: Security Implementation (12 subtasks)
- [ ] **33.1** Implement JWT authentication: secure token generation with HS256 algorithm, token expiration (24 hours), refresh token mechanism (7 days)
- [ ] **33.2** Implement role-based access control: define roles (admin, accountant, manager, user), permission matrix (module and feature level), enforce at API level
- [ ] **33.3** Implement field-level security: encrypt sensitive fields at rest (password_hash with bcrypt, tax_id, bank account numbers), AES-256 encryption
- [ ] **33.4** Configure HTTPS/TLS: obtain SSL certificates (Let's Encrypt or commercial), configure Nginx with TLS 1.3, HTTP Strict Transport Security (HSTS)
- [ ] **33.5** Implement rate limiting: protect APIs from abuse (100 requests per minute per IP), configure limits per endpoint (stricter for auth endpoints)
- [ ] **33.6** Implement CORS policy: configure allowed origins (production domains), allowed methods (GET, POST, PUT, DELETE), allowed headers (Authorization, Content-Type)
- [ ] **33.7** Implement SQL injection prevention: use parameterized queries exclusively, ORM protection (SQLAlchemy), validate all inputs
- [ ] **33.8** Implement XSS prevention: input sanitization on backend, output encoding in frontend, Content Security Policy (CSP) headers
- [ ] **33.9** Implement CSRF protection: CSRF tokens for state-changing operations, SameSite cookie attribute
- [ ] **33.10** Implement audit logging: log all security events (login attempts, authentication failures, authorization failures, sensitive data access), immutable audit records
- [ ] **33.11** Implement password policies: minimum length (12 characters), complexity requirements (uppercase, lowercase, digit, special character), expiration (90 days), password history (prevent reuse of last 5 passwords)
- [ ] **33.12** Implement data encryption: encrypt sensitive data at rest (passwords with bcrypt cost 12, payment card data with AES-256), key management (environment variables, secrets manager)

## Phase 34: Performance Optimization (10 subtasks)
- [ ] **34.1** Database optimization: run EXPLAIN ANALYZE on slow queries (> 1 second), optimize query plans, rewrite inefficient queries
- [ ] **34.2** Create database indexes: composite indexes for common query patterns (customer_id + invoice_date), covering indexes (include all queried columns), partial indexes (where clause in index)
- [ ] **34.3** Implement database connection pooling: optimize pool size (20-50 based on load testing), connection lifecycle management (max age, idle timeout)
- [ ] **34.4** Implement caching strategy: Redis cache for frequently accessed data (customers, products, GL accounts, system parameters), cache invalidation on updates, TTL configuration (5 minutes to 1 hour based on data volatility)
- [ ] **34.5** Optimize API responses: implement pagination (default 100 records, max 1000), filtering at database level, field selection (return only requested fields)
- [ ] **34.6** Implement API response compression: gzip compression for responses > 1KB, compression level 6
- [ ] **34.7** Optimize frontend bundle size: code splitting by route, lazy loading for non-critical components, tree shaking to remove unused code
- [ ] **34.8** Implement frontend caching: React Query cache configuration (staleTime: 5 minutes, cacheTime: 10 minutes), service worker for offline support
- [ ] **34.9** Optimize database queries: use eager loading for relationships (SQLAlchemy joinedload), avoid N+1 queries, use select_in_loading for collections
- [ ] **34.10** Create performance monitoring: APM tools (New Relic, DataDog, or Prometheus), query logging with slow query threshold (> 1 second), API endpoint latency tracking, set up alerts for p95 latency > 500ms

## Phase 35: Integration & GL Posting (8 subtasks)
- [ ] **35.1** Implement SL to GL posting: automatic journal entries for invoices (DR: AR account, CR: revenue account + tax liability), payments (DR: bank account, CR: AR account), write-offs (DR: bad debt expense, CR: AR account)
- [ ] **35.2** Implement PL to GL posting: automatic journal entries for supplier invoices (DR: expense/inventory account + tax receivable, CR: AP account), payments (DR: AP account, CR: bank account), accruals for received-not-invoiced goods
- [ ] **35.3** Implement ST to GL posting: inventory movements (receipt: DR inventory, CR AP/bank; issue: DR COGS, CR inventory; adjustment: DR/CR inventory), inventory valuation adjustments
- [ ] **35.4** Implement IRS to GL posting: tax transactions (DR/CR tax liability accounts), tax payments (DR: tax liability, CR: bank account), tax adjustments
- [ ] **35.5** Create GL posting validation: verify debit/credit balance (variance < 0.01), validate all accounts exist and are active, check period is open, prevent duplicate postings
- [ ] **35.6** Implement batch GL posting: process multiple transactions in single batch for performance, rollback entire batch on any error, log posting results
- [ ] **35.7** Create GL reconciliation reports: compare module totals to GL postings (SL invoices total = AR account movement), identify discrepancies, drill-down to source transactions
- [ ] **35.8** Implement GL posting reversal: create reversing journal entries (swap debits and credits), maintain audit trail (link to original entry), prevent reversal of reversed entries

## Phase 36: Deployment & DevOps (15 subtasks)
- [ ] **36.1** Create Docker images: Dockerfile for backend (FROM python:3.11-slim, multi-stage build), Dockerfile for frontend (FROM node:18-alpine, optimize production build)
- [ ] **36.2** Create docker-compose.yml: orchestrate all services (PostgreSQL, Redis, backend, frontend), configure networks, volumes (database persistence, file uploads)
- [ ] **36.3** Set up CI/CD pipeline: automated build on git push, run tests (backend pytest, frontend jest), build Docker images, push to container registry
- [ ] **36.4** Configure production database: PostgreSQL on AWS RDS or managed service, connection pooling (PgBouncer), automated backups (daily full + hourly incremental), retention (30 days)
- [ ] **36.5** Set up production environment: cloud hosting (AWS/GCP/Azure), load balancer (Nginx or ALB), auto-scaling (2-10 instances based on CPU), SSL termination
- [ ] **36.6** Configure environment variables: production secrets in AWS Secrets Manager or HashiCorp Vault, database URLs, API keys, JWT secret
- [ ] **36.7** Set up monitoring: application logs to CloudWatch or ELK stack, error tracking with Sentry, performance monitoring with New Relic or DataDog
- [ ] **36.8** Configure database backups: automated daily full backups, hourly incremental backups, point-in-time recovery enabled, backup retention (30 days full, 7 days incremental)
- [ ] **36.9** Set up log aggregation: centralized logging with ELK stack (Elasticsearch, Logstash, Kibana) or CloudWatch Logs, log retention policies (90 days), log search and analysis
- [ ] **36.10** Create deployment scripts: blue-green deployment strategy (zero downtime), health checks before routing traffic, automated rollback on health check failure
- [ ] **36.11** Configure CDN: serve static assets via CloudFront or Cloudflare, cache frontend build artifacts, optimize image delivery
- [ ] **36.12** Set up alerting: error rate alerts (> 1% of requests), performance alerts (p95 latency > 1 second), database alerts (connection pool exhaustion, high query times), security alerts (failed login attempts, unusual access patterns) via PagerDuty or Slack
- [ ] **36.13** Create runbooks: operational procedures (deployment, rollback, database restore), troubleshooting guides (common errors and fixes), escalation paths
- [ ] **36.14** Set up disaster recovery: multi-region backup replication, failover procedures (RTO: 4 hours, RPO: 1 hour), regular disaster recovery drills (quarterly)
- [ ] **36.15** Configure SSL/TLS certificates: automatic renewal with Let's Encrypt or cert-manager, certificate monitoring (alert 30 days before expiration)

## Phase 37: Documentation (12 subtasks)
- [ ] **37.1** Create technical architecture document: system overview diagram, architecture diagrams (infrastructure, application, data flow), technology stack with versions
- [ ] **37.2** Create API documentation: complete OpenAPI/Swagger documentation for all 200+ endpoints, request/response examples, authentication requirements, error codes
- [ ] **37.3** Create database schema documentation: ER diagrams for all modules (GL, SL, PL, ST, IRS), table descriptions, field definitions with data types and constraints, relationships diagram
- [ ] **37.4** Create business logic documentation: document all business rules migrated from COBOL (tax calculation, discount hierarchy, credit control, costing methods), include formulas and examples
- [ ] **37.5** Create user manual: end-user documentation for all modules (GL, SL, PL, ST, IRS), step-by-step workflows with screenshots, common tasks (create order, post invoice, generate report)
- [ ] **37.6** Create admin manual: system administration guide (user management, system parameters, backups), configuration settings, maintenance procedures
- [ ] **37.7** Create developer guide: setup instructions for local development, coding standards (PEP 8 for Python, ESLint rules for TypeScript), contribution guidelines, architecture overview
- [ ] **37.8** Create migration mapping document: COBOL program to Python service mapping (267 programs mapped), field mappings (COBOL data items to database columns), business logic equivalence verification
- [ ] **37.9** Create test documentation: test plans by module, test cases with expected results, test data descriptions, regression test procedures
- [ ] **37.10** Create security documentation: security architecture (authentication, authorization, encryption), authentication flow diagram, password policies, data encryption details
- [ ] **37.11** Create operations guide: deployment procedures (step-by-step), monitoring setup, troubleshooting common issues, performance tuning, database maintenance (vacuum, reindex)
- [ ] **37.12** Create training materials: video tutorials (screen recordings with narration), training presentations (PowerPoint slides), quick reference guides (cheat sheets for common tasks)

## Phase 38: User Acceptance Testing (8 subtasks)
- [ ] **38.1** Create UAT environment: production-like environment (same infrastructure, configuration), load test data (50+ customers, 200+ products, 100+ orders, 100+ invoices), separate database instance
- [ ] **38.2** Prepare UAT test cases: business-critical scenarios (order-to-cash, procure-to-pay, period-end close), edge cases (credit limit exceeded, out of stock, overpayment), COBOL parity validation (compare calculations)
- [ ] **38.3** Conduct UAT training: train business users on new system (2-day workshop), highlight differences from COBOL system, demonstrate all key features, provide user manuals
- [ ] **38.4** Execute UAT test cycles: systematic testing of all modules by business users (2-week test cycle), document results (pass/fail), capture feedback
- [ ] **38.5** Log and track UAT defects: use defect tracking system (Jira, GitHub Issues), classify by priority (critical/high/medium/low) and severity (blocking/major/minor), assign to developers
- [ ] **38.6** Fix UAT defects: address critical and high-priority issues before production (target: 100% critical and high fixed), retest fixed defects
- [ ] **38.7** Conduct UAT sign-off: formal acceptance from business stakeholders (signed approval document), verify all critical defects resolved, confirm system meets requirements
- [ ] **38.8** Create UAT report: summary of test results (total test cases, pass/fail count), defect summary (by priority/severity), outstanding issues, sign-off documentation

## Phase 39: Production Cutover (10 subtasks)
- [ ] **39.1** Create cutover plan: detailed timeline with task assignments, rollback triggers (conditions requiring rollback), communication plan (stakeholders notification)
- [ ] **39.2** Schedule cutover window: coordinate with business (weekend or off-hours), minimize disruption, communicate to all users
- [ ] **39.3** Execute final data migration: migrate production COBOL data to PostgreSQL, verify row counts match source, validate key totals (customer balances, inventory values, GL account balances)
- [ ] **39.4** Validate migrated data: run validation scripts (referential integrity, business rules), compare totals with COBOL system, spot-check sample records (100+ records per table)
- [ ] **39.5** Deploy production application: deploy backend Docker containers, deploy frontend build to CDN, update DNS records, enable SSL
- [ ] **39.6** Configure production settings: set environment variables (production database, API keys), configure monitoring and alerting, enable backups
- [ ] **39.7** Perform smoke tests: test critical paths (login, create order, post invoice, generate trial balance), verify all integrations (GL posting from SL/PL/ST), check API health endpoints
- [ ] **39.8** Monitor initial usage: closely monitor first 24 hours (error rates, performance metrics, user activity), set up war room for immediate issue resolution
- [ ] **39.9** Provide hypercare support: dedicated support team for first 2 weeks (24/7 availability), rapid issue resolution (SLA: 4 hours for critical, 24 hours for high), daily status reports
- [ ] **39.10** Decommission COBOL system: archive COBOL code and data (retain for 7 years for compliance), document lessons learned, conduct post-implementation review

## Phase 40: Post-Production Support & Optimization (8 subtasks)
- [ ] **40.1** Monitor system performance: track API response times (target: p95 < 500ms), database query performance (slow queries > 1 second), user experience metrics (page load times)
- [ ] **40.2** Address production issues: bug fixes (prioritize by severity), performance optimizations (slow endpoints, heavy queries), incorporate user feedback
- [ ] **40.3** Collect user feedback: surveys (satisfaction, usability), interviews with key users, support ticket analysis, feature requests
- [ ] **40.4** Optimize based on usage patterns: identify bottlenecks (slow endpoints, heavy database queries), optimize hot paths (most-used features), tune configuration (cache TTL, connection pools)
- [ ] **40.5** Enhance documentation: update based on production experience (common issues, workarounds), add troubleshooting tips (FAQ section), document workarounds for known limitations
- [ ] **40.6** Conduct retrospective: lessons learned (what went well, what didn't), process improvements for future migrations, update migration documentation
- [ ] **40.7** Plan enhancements: prioritize feature requests (MoSCoW method), identify modernization opportunities beyond COBOL parity (mobile app, API integrations, advanced analytics), create roadmap
- [ ] **40.8** Knowledge transfer: ensure operations and support teams fully trained (handover sessions), complete documentation handover, establish ongoing support process

To mark a task as complete, replace the space between the brackets with an X:
- Incomplete: ` - [ ] Task description`
- Complete: ` - [X] Task description`
