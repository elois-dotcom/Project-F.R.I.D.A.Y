--MUTABOBA_Elois_20252sen241_grpB_F.R.I.D.A.Y

-- Show the list of pluggable databases
  show pdbs;

-- Your admin user's default and temporary tablespaces.
  SELECT username, default_tablespace, temporary_tablespace
  FROM dba_users
  WHERE username = 'ELOIS_ADMIN';

-- Each tablespace with its size, autoextend setting and maximum size.
    SELECT tablespace_name, file_name, bytes/1024/1024 AS size_mb, autoextensible, maxbytes/1024/1024 AS max_size_mb
    FROM dba_data_files
    WHERE tablespace_name IN ('FRIDAY_DATA', 'FRIDAY_INDEX', 'FRIDAY_TEMP');


-- verify the database name and log mode
  SELECT name, log_mode FROM v$database;
