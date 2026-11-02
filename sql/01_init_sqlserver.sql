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
        error_message NVARCHAR(4000) NULL,
        updated_at DATETIME2(6) NOT NULL
            CONSTRAINT DF_stg_audit_log_updated_at DEFAULT SYSUTCDATETIME(),
        CONSTRAINT UQ_stg_audit_log_run_id UNIQUE (run_id),
        CONSTRAINT CK_stg_audit_log_status
            CHECK (status IN ('RUNNING', 'SUCCESS', 'FAILED'))
    );

    CREATE INDEX IX_stg_audit_log_pipeline_started_at
        ON stage.stg_audit_log (pipeline_name, started_at DESC);
END;
GO

IF OBJECT_ID(N'stage.stg_building', N'U') IS NULL
BEGIN
    CREATE TABLE stage.stg_building
    (
        site_id INT NULL,
        building_id INT NOT NULL PRIMARY KEY,
        primary_use NVARCHAR(200) NULL,
        square_feet BIGINT NULL,
        year_built INT NULL,
        floor_count INT NULL
    );
END;
GO

IF OBJECT_ID(N'stage.stg_energy', N'U') IS NULL
BEGIN
    CREATE TABLE stage.stg_energy
    (
        building_id INT NOT NULL,
        meter INT NOT NULL,
        [timestamp] DATETIME2(0) NOT NULL,
        meter_reading FLOAT NULL,
        CONSTRAINT PK_stg_energy
            PRIMARY KEY (building_id, meter, [timestamp])
    );
END;
GO

IF OBJECT_ID(N'stage.stg_weather', N'U') IS NULL
BEGIN
    CREATE TABLE stage.stg_weather
    (
        site_id INT NOT NULL,
        [timestamp] DATETIME2(0) NOT NULL,
        air_temperature FLOAT NULL,
        cloud_coverage FLOAT NULL,
        dew_temperature FLOAT NULL,
        precip_depth_1_hr FLOAT NULL,
        sea_level_pressure FLOAT NULL,
        wind_direction FLOAT NULL,
        wind_speed FLOAT NULL,
        CONSTRAINT PK_stg_weather
            PRIMARY KEY (site_id, [timestamp])
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM control.etl_watermark
    WHERE pipeline_name = N'energy_monthly_incremental'
)
BEGIN
    INSERT INTO control.etl_watermark
    (
        pipeline_name,
        last_successful_extraction_time
    )
    VALUES
    (
        N'energy_monthly_incremental',
        CAST('1900-01-01T00:00:00' AS DATETIME2(6))
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM control.etl_watermark
    WHERE pipeline_name = N'weather_monthly_incremental'
)
BEGIN
    INSERT INTO control.etl_watermark
    (
        pipeline_name,
        last_successful_extraction_time
    )
    VALUES
    (
        N'weather_monthly_incremental',
        CAST('1900-01-01T00:00:00' AS DATETIME2(6))
    );
END;
GO
