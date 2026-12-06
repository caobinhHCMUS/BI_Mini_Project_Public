IF DB_ID(N'bi_warehouse') IS NULL
    CREATE DATABASE bi_warehouse;
GO

USE bi_warehouse;
GO

IF SCHEMA_ID(N'stage') IS NULL
    EXEC(N'CREATE SCHEMA stage');
GO

IF SCHEMA_ID(N'control') IS NULL
    EXEC(N'CREATE SCHEMA control');
GO

IF SCHEMA_ID(N'dds') IS NULL
    EXEC(N'CREATE SCHEMA dds');
GO

IF SCHEMA_ID(N'dq') IS NULL
    EXEC(N'CREATE SCHEMA dq');
GO

IF OBJECT_ID(N'control.dq_rule', N'U') IS NULL
BEGIN
    CREATE TABLE control.dq_rule
    (
        rule_id BIGINT IDENTITY(1, 1) NOT NULL PRIMARY KEY,
        source_table SYSNAME NOT NULL,
        rule_type VARCHAR(40) NOT NULL,
        column_name SYSNAME NULL,
        parameters_json NVARCHAR(MAX) NULL,
        error_code VARCHAR(100) NOT NULL,
        priority INT NOT NULL,
        is_active BIT NOT NULL CONSTRAINT DF_dq_rule_is_active DEFAULT 1,
        CONSTRAINT CK_dq_rule_type CHECK
            (rule_type IN ('NOT_NULL', 'MIN_VALUE', 'MAX_VALUE', 'BETWEEN', 'UNIQUE_KEY', 'REFERENCE_EXISTS')),
        CONSTRAINT CK_dq_rule_parameters_json CHECK
            (parameters_json IS NULL OR ISJSON(parameters_json) = 1),
        CONSTRAINT CK_dq_rule_priority CHECK (priority > 0)
    );
END;
GO

-- Seed only missing rules so rerunning the initialization script keeps user edits.
INSERT INTO control.dq_rule
    (source_table, rule_type, column_name, parameters_json, error_code, priority)
SELECT seed.source_table, seed.rule_type, seed.column_name,
       seed.parameters_json, seed.error_code, seed.priority
FROM (VALUES
    (N'stg_building', 'MIN_VALUE', N'building_id', N'{"min":0}', 'INVALID_BUILDING_ID', 10),
    (N'stg_building', 'NOT_NULL', N'site_id', NULL, 'INVALID_SITE_ID', 20),
    (N'stg_building', 'MIN_VALUE', N'site_id', N'{"min":0}', 'INVALID_SITE_ID', 21),
    (N'stg_building', 'NOT_NULL', N'square_feet', NULL, 'INVALID_SQUARE_FEET', 30),
    (N'stg_building', 'MIN_VALUE', N'square_feet', N'{"min":1}', 'INVALID_SQUARE_FEET', 31),
    (N'stg_building', 'MAX_VALUE', N'year_built', N'{"max":2016}', 'INVALID_YEAR_BUILT', 40),
    (N'stg_building', 'UNIQUE_KEY', NULL, N'{"columns":["building_id"]}', 'DUPLICATE_BUILDING_ID', 50),
    (N'stg_train', 'MIN_VALUE', N'building_id', N'{"min":0}', 'INVALID_BUILDING_ID', 10),
    (N'stg_train', 'BETWEEN', N'meter', N'{"min":0,"max":3}', 'INVALID_METER_CODE', 20),
    (N'stg_train', 'NOT_NULL', N'timestamp', NULL, 'INVALID_TIMESTAMP', 30),
    (N'stg_train', 'NOT_NULL', N'meter_reading', NULL, 'INVALID_METER_READING', 40),
    (N'stg_train', 'MIN_VALUE', N'meter_reading', N'{"min":0}', 'INVALID_METER_READING', 41),
    (N'stg_train', 'UNIQUE_KEY', NULL, N'{"columns":["building_id","meter","timestamp"]}', 'DUPLICATE_ENERGY_GRAIN', 50),
    (N'stg_train', 'REFERENCE_EXISTS', N'building_id', N'{"model":"stg_building","reference_column":"building_id"}', 'MISSING_DIM_BUILDING', 60),
    (N'stg_weather', 'MIN_VALUE', N'site_id', N'{"min":0}', 'INVALID_SITE_ID', 10),
    (N'stg_weather', 'NOT_NULL', N'timestamp', NULL, 'INVALID_TIMESTAMP', 20),
    (N'stg_weather', 'MIN_VALUE', N'wind_speed', N'{"min":0}', 'INVALID_WIND_SPEED', 30),
    (N'stg_weather', 'BETWEEN', N'wind_direction', N'{"min":0,"max":360}', 'INVALID_WIND_DIRECTION', 40),
    (N'stg_weather', 'BETWEEN', N'cloud_coverage', N'{"min":0,"max":9}', 'INVALID_CLOUD_COVERAGE', 50),
    (N'stg_weather', 'MIN_VALUE', N'precip_depth_1_hr', N'{"min":0}', 'INVALID_PRECIP_DEPTH', 60),
    (N'stg_weather', 'UNIQUE_KEY', NULL, N'{"columns":["site_id","timestamp"]}', 'DUPLICATE_WEATHER_GRAIN', 70)
) AS seed(source_table, rule_type, column_name, parameters_json, error_code, priority)
WHERE NOT EXISTS
(
    SELECT 1 FROM control.dq_rule AS existing
    WHERE existing.source_table = seed.source_table
      AND existing.rule_type = seed.rule_type
      AND ISNULL(existing.column_name, N'') = ISNULL(seed.column_name, N'')
      AND existing.error_code = seed.error_code
);
GO

IF OBJECT_ID(N'control.etl_watermark', N'U') IS NULL
BEGIN
    CREATE TABLE control.etl_watermark
    (
        pipeline_name NVARCHAR(128) NOT NULL PRIMARY KEY,
        last_successful_extraction_time DATETIME2(6) NOT NULL,
        updated_at DATETIME2(6) NOT NULL
            CONSTRAINT DF_etl_watermark_updated_at DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID(N'control.etl_run_log', N'U') IS NULL
BEGIN
    CREATE TABLE control.etl_run_log
    (
        run_id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
        pipeline_name NVARCHAR(128) NOT NULL,
        load_type VARCHAR(20) NOT NULL,
        status VARCHAR(20) NOT NULL,
        lset DATETIME2(6) NULL,
        cet DATETIME2(6) NULL,
        source_rows BIGINT NOT NULL DEFAULT 0,
        selected_rows BIGINT NOT NULL DEFAULT 0,
        loaded_rows BIGINT NOT NULL DEFAULT 0,
        rejected_rows BIGINT NOT NULL DEFAULT 0,
        source_files NVARCHAR(MAX) NULL,
        failed_block NVARCHAR(128) NULL,
        error_message NVARCHAR(MAX) NULL,
        started_at DATETIME2(6) NOT NULL,
        finished_at DATETIME2(6) NULL
    );
END;
GO

IF OBJECT_ID(N'control.source_row_state', N'U') IS NULL
BEGIN
    CREATE TABLE control.source_row_state
    (
        source_name NVARCHAR(128) NOT NULL,
        row_key_hash CHAR(64) NOT NULL,
        row_hash CHAR(64) NOT NULL,
        first_seen_at DATETIME2(6) NOT NULL,
        last_seen_at DATETIME2(6) NOT NULL,
        CONSTRAINT PK_source_row_state
            PRIMARY KEY (source_name, row_key_hash)
    );
END;
GO

IF OBJECT_ID(N'stage.stg_audit_log', N'U') IS NULL
BEGIN
    CREATE TABLE stage.stg_audit_log
    (
        audit_id BIGINT IDENTITY(1, 1) NOT NULL PRIMARY KEY,
        run_id UNIQUEIDENTIFIER NOT NULL,
        pipeline_name NVARCHAR(128) NOT NULL,
        status VARCHAR(20) NOT NULL,
        started_at DATETIME2(6) NOT NULL,
        finished_at DATETIME2(6) NULL,
        loaded_rows BIGINT NOT NULL
            CONSTRAINT DF_stg_audit_log_loaded_rows DEFAULT 0,
        inserted_rows BIGINT NOT NULL
            CONSTRAINT DF_stg_audit_log_inserted_rows DEFAULT 0,
        updated_rows BIGINT NOT NULL
            CONSTRAINT DF_stg_audit_log_updated_rows DEFAULT 0,
        updated_row_ids NVARCHAR(MAX) NOT NULL
            CONSTRAINT DF_stg_audit_log_updated_row_ids DEFAULT N'[]',
        error_message NVARCHAR(4000) NULL,
        updated_at DATETIME2(6) NOT NULL
            CONSTRAINT DF_stg_audit_log_updated_at DEFAULT SYSUTCDATETIME(),
        CONSTRAINT UQ_stg_audit_log_run_id UNIQUE (run_id),
        CONSTRAINT CK_stg_audit_log_status
            CHECK (status IN ('RUNNING', 'SUCCESS', 'FAILED')),
        CONSTRAINT CK_stg_audit_log_updated_row_ids
            CHECK (ISJSON(updated_row_ids, ARRAY) = 1)
    );

    CREATE INDEX IX_stg_audit_log_pipeline_started_at
        ON stage.stg_audit_log (pipeline_name, started_at DESC);
END;
GO

-- Existing audit rows predate row IDs, so their lists start empty.
IF COL_LENGTH(N'stage.stg_audit_log', N'updated_row_ids') IS NULL
    ALTER TABLE stage.stg_audit_log ADD updated_row_ids NVARCHAR(MAX) NOT NULL
        CONSTRAINT DF_stg_audit_log_updated_row_ids DEFAULT N'[]' WITH VALUES;
GO

IF NOT EXISTS
(
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'stage.stg_audit_log')
      AND name = N'CK_stg_audit_log_updated_row_ids'
)
    ALTER TABLE stage.stg_audit_log ADD CONSTRAINT CK_stg_audit_log_updated_row_ids
        CHECK (ISJSON(updated_row_ids, ARRAY) = 1);
GO

IF OBJECT_ID(N'dds.dds_audit_log', N'U') IS NULL
BEGIN
    CREATE TABLE dds.dds_audit_log
    (
        audit_id BIGINT IDENTITY(1, 1) NOT NULL PRIMARY KEY,
        run_id UNIQUEIDENTIFIER NOT NULL,
        audit_level VARCHAR(20) NOT NULL,
        pipeline_name NVARCHAR(128) NOT NULL,
        model_name NVARCHAR(256) NULL,
        target_schema SYSNAME NULL,
        target_object SYSNAME NULL,
        materialization VARCHAR(20) NULL,
        status VARCHAR(20) NOT NULL,
        started_at DATETIME2(6) NOT NULL,
        finished_at DATETIME2(6) NULL,
        loaded_rows BIGINT NOT NULL
            CONSTRAINT DF_dds_audit_log_loaded_rows DEFAULT 0,
        inserted_rows BIGINT NOT NULL
            CONSTRAINT DF_dds_audit_log_inserted_rows DEFAULT 0,
        updated_rows BIGINT NOT NULL
            CONSTRAINT DF_dds_audit_log_updated_rows DEFAULT 0,
        rejected_rows BIGINT NOT NULL
            CONSTRAINT DF_dds_audit_log_rejected_rows DEFAULT 0,
        rejected_row_rules NVARCHAR(MAX) NOT NULL
            CONSTRAINT DF_dds_audit_log_rejected_row_rules DEFAULT N'[]',
        error_message NVARCHAR(4000) NULL,
        updated_at DATETIME2(6) NOT NULL
            CONSTRAINT DF_dds_audit_log_updated_at DEFAULT SYSUTCDATETIME(),
        CONSTRAINT UQ_dds_audit_log_run_level_model
            UNIQUE (run_id, audit_level, model_name),
        CONSTRAINT CK_dds_audit_log_level
            CHECK (audit_level IN ('PIPELINE', 'MODEL')),
        CONSTRAINT CK_dds_audit_log_status
            CHECK (status IN ('RUNNING', 'SUCCESS', 'FAILED'))
    );

    CREATE INDEX IX_dds_audit_log_pipeline_started_at
        ON dds.dds_audit_log (pipeline_name, started_at DESC);
END;
GO

-- Add the audit fields to databases initialized before this change.
IF COL_LENGTH(N'dds.dds_audit_log', N'rejected_rows') IS NULL
    ALTER TABLE dds.dds_audit_log ADD rejected_rows BIGINT NOT NULL
        CONSTRAINT DF_dds_audit_log_rejected_rows DEFAULT 0;
GO

IF COL_LENGTH(N'dds.dds_audit_log', N'rejected_row_rules') IS NULL
    ALTER TABLE dds.dds_audit_log ADD rejected_row_rules NVARCHAR(MAX) NOT NULL
        CONSTRAINT DF_dds_audit_log_rejected_row_rules DEFAULT N'[]';
GO

IF OBJECT_ID(N'stage.stg_building', N'U') IS NULL
BEGIN
    CREATE TABLE stage.stg_building
    (
        row_id BIGINT IDENTITY(1, 1) NOT NULL
            CONSTRAINT PK_stg_building_row_id PRIMARY KEY,
        site_id INT NULL,
        building_id INT NOT NULL,
        primary_use NVARCHAR(200) NULL,
        square_feet BIGINT NULL,
        year_built INT NULL,
        floor_count INT NULL
    );
END;
GO

IF COL_LENGTH(N'stage.stg_building', N'row_id') IS NULL
    ALTER TABLE stage.stg_building ADD row_id BIGINT IDENTITY(1, 1) NOT NULL;
GO

IF NOT EXISTS
(
    SELECT 1 FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'stage.stg_building') AND type = 'PK'
)
    ALTER TABLE stage.stg_building ADD CONSTRAINT PK_stg_building_row_id PRIMARY KEY (row_id);
GO

IF OBJECT_ID(N'stage.stg_train', N'U') IS NULL
BEGIN
    CREATE TABLE stage.stg_train
    (
        row_id BIGINT IDENTITY(1, 1) NOT NULL
            CONSTRAINT PK_stg_train_row_id PRIMARY KEY,
        building_id INT NOT NULL,
        meter INT NOT NULL,
        [timestamp] DATETIME2(0) NOT NULL,
        meter_reading FLOAT NULL
    );
END;
GO

IF COL_LENGTH(N'stage.stg_train', N'row_id') IS NULL
    ALTER TABLE stage.stg_train ADD row_id BIGINT IDENTITY(1, 1) NOT NULL;
GO

IF NOT EXISTS
(
    SELECT 1 FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'stage.stg_train') AND type = 'PK'
)
    ALTER TABLE stage.stg_train ADD CONSTRAINT PK_stg_train_row_id PRIMARY KEY (row_id);
GO

IF OBJECT_ID(N'stage.stg_weather', N'U') IS NULL
BEGIN
    CREATE TABLE stage.stg_weather
    (
        row_id BIGINT IDENTITY(1, 1) NOT NULL
            CONSTRAINT PK_stg_weather_row_id PRIMARY KEY,
        site_id INT NOT NULL,
        [timestamp] DATETIME2(0) NOT NULL,
        air_temperature FLOAT NULL,
        cloud_coverage FLOAT NULL,
        dew_temperature FLOAT NULL,
        precip_depth_1_hr FLOAT NULL,
        sea_level_pressure FLOAT NULL,
        wind_direction FLOAT NULL,
        wind_speed FLOAT NULL
    );
END;
GO

IF COL_LENGTH(N'stage.stg_weather', N'row_id') IS NULL
    ALTER TABLE stage.stg_weather ADD row_id BIGINT IDENTITY(1, 1) NOT NULL;
GO

IF NOT EXISTS
(
    SELECT 1 FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'stage.stg_weather') AND type = 'PK'
)
    ALTER TABLE stage.stg_weather ADD CONSTRAINT PK_stg_weather_row_id PRIMARY KEY (row_id);
GO

IF NOT EXISTS
(
    SELECT 1
    FROM control.etl_watermark
    WHERE pipeline_name = N'train_incremental'
)
BEGIN
    INSERT INTO control.etl_watermark
    (
        pipeline_name,
        last_successful_extraction_time
    )
    VALUES
    (
        N'train_incremental',
        CAST('1900-01-01T00:00:00' AS DATETIME2(6))
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM control.etl_watermark
    WHERE pipeline_name = N'weather_incremental'
)
BEGIN
    INSERT INTO control.etl_watermark
    (
        pipeline_name,
        last_successful_extraction_time
    )
    VALUES
    (
        N'weather_incremental',
        CAST('1900-01-01T00:00:00' AS DATETIME2(6))
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM control.etl_watermark
    WHERE pipeline_name = N'building_incremental'
)
BEGIN
    INSERT INTO control.etl_watermark
    (
        pipeline_name,
        last_successful_extraction_time
    )
    VALUES
    (
        N'building_incremental',
        CAST('1900-01-01T00:00:00' AS DATETIME2(6))
    );
END;
GO
