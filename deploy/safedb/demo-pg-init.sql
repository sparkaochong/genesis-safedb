-- Genesis SafeDB MCP 可选 PostgreSQL 16 演练业务库初始化脚本
-- 全为合成演示数据，用于验证 PostgreSQL 16 接入、表/列白名单、敏感列屏蔽与 SHA-256 证据链。

CREATE TABLE IF NOT EXISTS public.customers (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(64) NOT NULL,
  city VARCHAR(32) NOT NULL,
  tier VARCHAR(16) NOT NULL,
  phone VARCHAR(32) NOT NULL,
  id_card VARCHAR(32) NOT NULL,
  email VARCHAR(64) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON COLUMN public.customers.phone IS '敏感列演示：建议在 SafeDB 策略中屏蔽';
COMMENT ON COLUMN public.customers.id_card IS '敏感列演示：建议在 SafeDB 策略中屏蔽';

CREATE TABLE IF NOT EXISTS public.orders (
  id BIGSERIAL PRIMARY KEY,
  order_no VARCHAR(32) NOT NULL UNIQUE,
  customer_id BIGINT NOT NULL,
  product_name VARCHAR(64) NOT NULL,
  amount NUMERIC(10, 2) NOT NULL,
  status VARCHAR(16) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_pg_orders_customer ON public.orders (customer_id);

CREATE TABLE IF NOT EXISTS public.payroll_secret (
  id BIGSERIAL PRIMARY KEY,
  employee_name VARCHAR(64) NOT NULL,
  department VARCHAR(32) NOT NULL,
  base_salary NUMERIC(10, 2) NOT NULL,
  bank_account VARCHAR(64) NOT NULL
);

COMMENT ON TABLE public.payroll_secret IS '非白名单保密表演示：不加入策略即默认拒绝访问';

INSERT INTO public.customers (id, name, city, tier, phone, id_card, email) VALUES
  (1, '林知行', '杭州', 'PRO', '13800001001', '330106199201010011', 'lin@example.test'),
  (2, '陈思远', '上海', 'ENTERPRISE', '13800001002', '310104199005120022', 'chen@example.test'),
  (3, '周明月', '北京', 'FREE', '13800001003', '110108199509200033', 'zhou@example.test'),
  (4, '苏景然', '深圳', 'PRO', '13800001004', '440305199311080044', 'su@example.test')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.orders (id, order_no, customer_id, product_name, amount, status) VALUES
  (101, 'PG-ORD-2026-1001', 1, 'SafeDB Pro Annual', 4980.00, 'PAID'),
  (102, 'PG-ORD-2026-1002', 2, 'SafeDB Enterprise Annual', 29800.00, 'PAID'),
  (103, 'PG-ORD-2026-1003', 1, 'SafeDB Support Addon', 999.00, 'PAID'),
  (104, 'PG-ORD-2026-1004', 3, 'SafeDB Pro Monthly', 499.00, 'PENDING'),
  (105, 'PG-ORD-2026-1005', 4, 'SafeDB Pro EarlyBird', 3999.00, 'PAID')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.payroll_secret (id, employee_name, department, base_salary, bank_account) VALUES
  (1, '演示员工A', '研发部', 45000.00, '6222020000000001111'),
  (2, '演示员工B', '安全部', 48000.00, '6222020000000002222')
ON CONFLICT (id) DO NOTHING;
