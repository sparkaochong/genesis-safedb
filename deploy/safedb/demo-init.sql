-- Genesis SafeDB MCP 可选演练业务库初始化脚本（仅启用 docker-compose.safedb.demo.yml 时运行）
-- 全为合成演示数据，用于外部工程师在不连接真实生产库的前提下 5 分钟完整体验白名单、敏感列屏蔽与 SHA-256 审计证据。

CREATE TABLE IF NOT EXISTS customers (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(64) NOT NULL,
  city VARCHAR(32) NOT NULL,
  tier VARCHAR(16) NOT NULL,
  phone VARCHAR(32) NOT NULL COMMENT '敏感列演示：建议在 SafeDB 策略中屏蔽',
  id_card VARCHAR(32) NOT NULL COMMENT '敏感列演示：建议在 SafeDB 策略中屏蔽',
  email VARCHAR(64) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS orders (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  order_no VARCHAR(32) NOT NULL UNIQUE,
  customer_id BIGINT NOT NULL,
  product_name VARCHAR(64) NOT NULL,
  amount DECIMAL(10, 2) NOT NULL,
  status VARCHAR(16) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_orders_customer (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS payroll_secret (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  employee_name VARCHAR(64) NOT NULL,
  department VARCHAR(32) NOT NULL,
  base_salary DECIMAL(10, 2) NOT NULL,
  bank_account VARCHAR(64) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='非白名单保密表演示：不加入策略即默认拒绝访问';

INSERT INTO customers (id, name, city, tier, phone, id_card, email) VALUES
  (1, '林知行', '杭州', 'PRO', '13800001001', '330106199201010011', 'lin@example.test'),
  (2, '陈思远', '上海', 'ENTERPRISE', '13800001002', '310104199005120022', 'chen@example.test'),
  (3, '周明月', '北京', 'FREE', '13800001003', '110108199509200033', 'zhou@example.test'),
  (4, '苏景然', '深圳', 'PRO', '13800001004', '440305199311080044', 'su@example.test')
ON DUPLICATE KEY UPDATE name = VALUES(name);

INSERT INTO orders (id, order_no, customer_id, product_name, amount, status) VALUES
  (101, 'ORD-2026-1001', 1, 'SafeDB Team Annual', 3999.00, 'PAID'),
  (102, 'ORD-2026-1002', 2, 'SafeDB Enterprise Annual', 19999.00, 'PAID'),
  (103, 'ORD-2026-1003', 1, 'SafeDB Support Addon', 999.00, 'PAID'),
  (104, 'ORD-2026-1004', 3, 'SafeDB Team Monthly', 399.00, 'PENDING'),
  (105, 'ORD-2026-1005', 4, 'SafeDB Team Annual', 3999.00, 'PAID')
ON DUPLICATE KEY UPDATE status = VALUES(status);

INSERT INTO payroll_secret (id, employee_name, department, base_salary, bank_account) VALUES
  (1, '演示员工A', '研发部', 45000.00, '6222020000000001111'),
  (2, '演示员工B', '安全部', 48000.00, '6222020000000002222')
ON DUPLICATE KEY UPDATE department = VALUES(department);
