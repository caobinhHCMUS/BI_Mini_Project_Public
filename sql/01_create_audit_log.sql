-- Ensure staging schema exists
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'staging')
BEGIN
    EXEC('CREATE SCHEMA staging');
END
GO

-- Create staging audit log table
IF OBJECT_ID('staging.stg_audit_log', 'U') IS NULL
BEGIN
    CREATE TABLE staging.stg_audit_log (
        log_id INT IDENTITY(1,1) PRIMARY KEY,
        pipeline_name VARCHAR(100) NOT NULL,
        block_name VARCHAR(100) NULL,
        execution_status VARCHAR(20) NOT NULL, -- 'SUCCESS', 'FAILED', 'RUNNING'
        records_processed INT DEFAULT 0,
        execution_duration_sec DECIMAL(10,2) NULL,
        error_message NVARCHAR(MAX) NULL,
        created_at DATETIME2 DEFAULT SYSDATETIME()
    );

    CREATE NONCLUSTERED INDEX IX_stg_audit_log_pipeline_status
        ON staging.stg_audit_log (pipeline_name, execution_status, created_at DESC);
END
GO
