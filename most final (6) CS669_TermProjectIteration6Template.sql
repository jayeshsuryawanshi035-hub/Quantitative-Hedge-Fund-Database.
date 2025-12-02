--TABLES
--Replace this with your table creations (including the history table).

-- 1. Independent Tables (Parents)
CREATE TABLE Industry (
    IndustryID NUMBER(12) NOT NULL PRIMARY KEY,
    IndustryName VARCHAR2(255) NOT NULL
);

CREATE TABLE Investor (
    InvestorID NUMBER(12) NOT NULL PRIMARY KEY,
    FirstName VARCHAR2(100) NOT NULL,
    LastName VARCHAR2(100) NOT NULL,
    Email VARCHAR2(255) NOT NULL UNIQUE
);

CREATE TABLE Portfolio_Manager (
    ManagerID NUMBER(12) NOT NULL PRIMARY KEY,
    FirstName VARCHAR2(100) NOT NULL,
    LastName VARCHAR2(100) NOT NULL,
    Email VARCHAR2(255) NOT NULL UNIQUE
);

CREATE TABLE Portfolio (
    PortfolioID NUMBER(12) NOT NULL PRIMARY KEY,
    PortfolioName VARCHAR2(255) NOT NULL,
    Strategy VARCHAR2(100)
);

-- 2. Security and Subtypes
CREATE TABLE Security (
    SecurityID NUMBER(12) NOT NULL PRIMARY KEY,
    TickerSymbol VARCHAR2(20) NOT NULL UNIQUE,
    SecurityName VARCHAR2(255) NOT NULL,
    IndustryID NUMBER(12) NOT NULL,
    SecurityType CHAR(1) NOT NULL,
    FOREIGN KEY (IndustryID) REFERENCES Industry(IndustryID)
);

CREATE TABLE Stock (
    SecurityID NUMBER(12) NOT NULL PRIMARY KEY,
    Exchange VARCHAR2(50),
    FOREIGN KEY (SecurityID) REFERENCES Security(SecurityID)
);

CREATE TABLE Bond (
    SecurityID NUMBER(12) NOT NULL PRIMARY KEY,
    CouponRate NUMBER(5, 2),
    MaturityDate DATE,
    FOREIGN KEY (SecurityID) REFERENCES Security(SecurityID)
);

CREATE TABLE Option_Contract (
    SecurityID NUMBER(12) NOT NULL PRIMARY KEY,
    UnderlyingSecurityID NUMBER(12) NOT NULL,
    StrikePrice NUMBER(10, 2) NOT NULL,
    ExpirationDate DATE NOT NULL,
    OptionType VARCHAR2(4) NOT NULL,
    FOREIGN KEY (SecurityID) REFERENCES Security(SecurityID),
    FOREIGN KEY (UnderlyingSecurityID) REFERENCES Security(SecurityID)
);

-- 3. Capital Management Tables
CREATE TABLE Capital_Account (
    AccountID NUMBER(12) NOT NULL PRIMARY KEY,
    InvestorID NUMBER(12) NOT NULL,
    AccountBalance NUMBER(18, 2) NOT NULL,
    AccountOpenDate DATE NOT NULL,
    FOREIGN KEY (InvestorID) REFERENCES Investor(InvestorID)
);

-- NEW HISTORY TABLE (Iteration 6 Requirement)
CREATE TABLE Balance_History (
    HistoryID NUMBER(12) NOT NULL PRIMARY KEY,
    OldBalance NUMBER(18, 2) NOT NULL,
    NewBalance NUMBER(18, 2) NOT NULL,
    AccountID NUMBER(12) NOT NULL,
    ChangeDate DATE NOT NULL,
    FOREIGN KEY (AccountID) REFERENCES Capital_Account(AccountID)
);

CREATE TABLE Transaction (
    TransactionID NUMBER(12) NOT NULL PRIMARY KEY,
    AccountID NUMBER(12) NOT NULL,
    TransactionType VARCHAR2(20) NOT NULL,
    TransactionAmount NUMBER(18, 2) NOT NULL,
    TransactionDate TIMESTAMP NOT NULL,
    FOREIGN KEY (AccountID) REFERENCES Capital_Account(AccountID)
);

-- 4. Trade Execution Tables
CREATE TABLE Trade_Order (
    OrderID NUMBER(12) NOT NULL PRIMARY KEY,
    ManagerID NUMBER(12) NOT NULL,
    PortfolioID NUMBER(12) NOT NULL,
    SecurityID NUMBER(12) NOT NULL,
    OrderType VARCHAR2(20) NOT NULL,
    Quantity NUMBER(12) NOT NULL,
    OrderStatus VARCHAR2(20) NOT NULL,
    FOREIGN KEY (ManagerID) REFERENCES Portfolio_Manager(ManagerID),
    FOREIGN KEY (PortfolioID) REFERENCES Portfolio(PortfolioID),
    FOREIGN KEY (SecurityID) REFERENCES Security(SecurityID)
);

CREATE TABLE Trade (
    TradeID NUMBER(12) NOT NULL PRIMARY KEY,
    OrderID NUMBER(12) NOT NULL,
    ExecutionPrice NUMBER(10, 4) NOT NULL,
    ExecutionQuantity NUMBER(12) NOT NULL,
    ExecutionTimestamp TIMESTAMP NOT NULL,
    FOREIGN KEY (OrderID) REFERENCES Trade_Order(OrderID)
);

CREATE TABLE Position (
    PositionID NUMBER(12) NOT NULL PRIMARY KEY,
    PortfolioID NUMBER(12) NOT NULL,
    SecurityID NUMBER(12) NOT NULL,
    TotalQuantity NUMBER(18) NOT NULL,
    AverageCost NUMBER(18, 6) NOT NULL,
    FOREIGN KEY (PortfolioID) REFERENCES Portfolio(PortfolioID),
    FOREIGN KEY (SecurityID) REFERENCES Security(SecurityID)
);

--SEQUENCES
--Replace this with your sequence creations (including the one for the history table).

CREATE SEQUENCE Industry_Seq START WITH 1;
CREATE SEQUENCE Investor_Seq START WITH 1001;
CREATE SEQUENCE Portfolio_Manager_Seq START WITH 1;
CREATE SEQUENCE Portfolio_Seq START WITH 1;
CREATE SEQUENCE Security_Seq START WITH 10001;
CREATE SEQUENCE Capital_Account_Seq START WITH 50001;
CREATE SEQUENCE Transaction_Seq START WITH 70001;
CREATE SEQUENCE Trade_Order_Seq START WITH 90001;
CREATE SEQUENCE Trade_Seq START WITH 150001;
CREATE SEQUENCE Position_Seq START WITH 30001;

-- NEW HISTORY SEQUENCE
CREATE SEQUENCE Balance_History_Seq START WITH 1;

--INDEXES
--Replace this with your index creations.

-- Foreign Key Indexes
CREATE INDEX idx_sec_industry ON Security(IndustryID);
CREATE INDEX idx_opt_underlying ON Option_Contract(UnderlyingSecurityID);
CREATE INDEX idx_cap_investor ON Capital_Account(InvestorID);
CREATE INDEX idx_trans_account ON Transaction(AccountID);
CREATE INDEX idx_ord_manager ON Trade_Order(ManagerID);
CREATE INDEX idx_ord_portfolio ON Trade_Order(PortfolioID);
CREATE INDEX idx_ord_security ON Trade_Order(SecurityID);
CREATE INDEX idx_trade_order ON Trade(OrderID);
CREATE INDEX idx_pos_portfolio ON Position(PortfolioID);
CREATE INDEX idx_pos_security ON Position(SecurityID);

-- NEW HISTORY TABLE INDEX (Iteration 6 Requirement)
CREATE INDEX idx_bal_hist_account ON Balance_History(AccountID);

-- Query-Driven Indexes
CREATE UNIQUE INDEX idx_sec_ticker ON Security(TickerSymbol);
CREATE INDEX idx_trade_time ON Trade(ExecutionTimestamp);

-- Subtype Indexes (FKs that are also PKs)
CREATE UNIQUE INDEX idx_stock_sec ON Stock(SecurityID);
CREATE UNIQUE INDEX idx_bond_sec ON Bond(SecurityID);
CREATE UNIQUE INDEX idx_opt_sec ON Option_Contract(SecurityID);

--STORED PROCEDURES
--Replace this with your stored procedure definitions.

-- Procedure 1: Onboard New Investor (Transactional)
CREATE OR REPLACE PROCEDURE sp_AddNewInvestor(
    p_FirstName IN VARCHAR2,
    p_LastName IN VARCHAR2,
    p_Email IN VARCHAR2,
    p_InitialDepositAmount IN NUMBER
) AS
    v_InvestorID NUMBER;
    v_AccountID NUMBER;
BEGIN
    -- 1. Create Investor
    v_InvestorID := Investor_Seq.NEXTVAL;
    INSERT INTO Investor (InvestorID, FirstName, LastName, Email) 
    VALUES (v_InvestorID, p_FirstName, p_LastName, p_Email);

    -- 2. Create Capital Account
    v_AccountID := Capital_Account_Seq.NEXTVAL;
    INSERT INTO Capital_Account (AccountID, InvestorID, AccountBalance, AccountOpenDate)
    VALUES (v_AccountID, v_InvestorID, p_InitialDepositAmount, SYSDATE);

    -- 3. Log Initial Transaction
    INSERT INTO Transaction (TransactionID, AccountID, TransactionType, TransactionAmount, TransactionDate)
    VALUES (Transaction_Seq.NEXTVAL, v_AccountID, 'Subscription', p_InitialDepositAmount, SYSDATE);

    COMMIT;
END;
/

-- Procedure 2: Place Trade Order
CREATE OR REPLACE PROCEDURE sp_PlaceTradeOrder(
    p_ManagerID IN NUMBER,
    p_PortfolioID IN NUMBER,
    p_SecurityID IN NUMBER,
    p_Quantity IN NUMBER,
    p_OrderType IN VARCHAR2
) AS
BEGIN
    INSERT INTO Trade_Order (OrderID, ManagerID, PortfolioID, SecurityID, OrderType, Quantity, OrderStatus)
    VALUES (Trade_Order_Seq.NEXTVAL, p_ManagerID, p_PortfolioID, p_SecurityID, p_OrderType, p_Quantity, 'New');

    COMMIT;
END;
/

--TRIGGERS
--Replace this with your history table trigger.

CREATE OR REPLACE TRIGGER trg_Balance_History
AFTER UPDATE OF AccountBalance ON Capital_Account
FOR EACH ROW
BEGIN
    IF :OLD.AccountBalance <> :NEW.AccountBalance THEN
        INSERT INTO Balance_History (
            HistoryID,
            OldBalance,
            NewBalance,
            AccountID,
            ChangeDate
        ) VALUES (
            Balance_History_Seq.NEXTVAL,
            :OLD.AccountBalance,
            :NEW.AccountBalance,
            :NEW.AccountID,
            SYSDATE
        );
    END IF;
END;
/

--QUERIES
--Replace this with your queries (including any queries used for data visualizations).

-- 1. Audit Trail Query (From Iteration 5)
SELECT 
    t.TradeID, 
    pm.FirstName || ' ' || pm.LastName AS ManagerName,
    s.TickerSymbol, 
    i.IndustryName,
    t.ExecutionQuantity, 
    t.ExecutionPrice, 
    t.ExecutionTimestamp
FROM Trade t
JOIN Trade_Order o ON t.OrderID = o.OrderID
JOIN Portfolio_Manager pm ON o.ManagerID = pm.ManagerID
JOIN Security s ON o.SecurityID = s.SecurityID
JOIN Industry i ON s.IndustryID = i.IndustryID
ORDER BY t.ExecutionTimestamp DESC;

-- 2. Portfolio View Query (From Iteration 5)
SELECT 
    s.TickerSymbol, s.SecurityName, s.SecurityType,
    st.Exchange,
    b.CouponRate, b.MaturityDate,
    opt.StrikePrice, opt.ExpirationDate
FROM Position pos
JOIN Security s ON pos.SecurityID = s.SecurityID
LEFT JOIN Stock st ON s.SecurityID = st.SecurityID
LEFT JOIN Bond b ON s.SecurityID = b.SecurityID
LEFT JOIN Option_Contract opt ON s.SecurityID = opt.SecurityID
WHERE pos.PortfolioID = 1;

-- 3. Industry Exposure View & Query (Visualization 1 Data)
CREATE OR REPLACE VIEW V_Portfolio_Industry_Exposure AS
SELECT 
    p.PortfolioName,
    i.IndustryName,
    SUM(pos.TotalQuantity * pos.AverageCost) AS CostBasis_Exposure
FROM Position pos
JOIN Security s ON pos.SecurityID = s.SecurityID
JOIN Industry i ON s.IndustryID = i.IndustryID
JOIN Portfolio p ON pos.PortfolioID = p.PortfolioID
GROUP BY p.PortfolioName, i.IndustryName;

SELECT * FROM V_Portfolio_Industry_Exposure
ORDER BY CostBasis_Exposure DESC;

-- 4. Trades by Security Type (Visualization 2 Data)
SELECT 
    CASE 
        WHEN s.SecurityType = 'S' THEN 'Stock'
        WHEN s.SecurityType = 'B' THEN 'Bond'
        WHEN s.SecurityType = 'O' THEN 'Option'
        ELSE 'Other'
    END AS Asset_Class,
    COUNT(*) as Trade_Count
FROM Trade_Order t
JOIN Security s ON t.SecurityID = s.SecurityID
GROUP BY s.SecurityType;

-- 5. History Table Verification
SELECT * FROM Balance_History;




#IF you're having any doubt 

-- OPTIONAL CLEANUP (Allows the TA to re-run the script safely)
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Trade CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Trade_Order CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Transaction CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Balance_History CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Capital_Account CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Position CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Stock CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Bond CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Option_Contract CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Security CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Portfolio CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Portfolio_Manager CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Investor CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Industry CASCADE CONSTRAINTS'; EXCEPTION WHEN OTHERS THEN NULL;
END;
/
-- DROP SEQUENCES
BEGIN
    FOR s IN (SELECT sequence_name FROM user_sequences) LOOP
        EXECUTE IMMEDIATE 'DROP SEQUENCE ' || s.sequence_name;
    END LOOP;
END;
/