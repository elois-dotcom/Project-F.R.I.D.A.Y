
--MUTABOBA_Elois_20252sen241_grpB_F.R.I.D.A.Y



--archivelogging is enabled at the CDB level, and all PDBs inherit this setting.

-- Archive logging cannot be enabled for a single Pluggable Database (PDB) because 
-- all PDBs inside an Oracle Multitenant environment share a single, 
-- unified set of Online Redo Logs owned by the root Container Database (CDB$ROOT).

--Steps to enable archive logging for the entire CDB:

--1. Connect to the CDB as a user with SYSDBA privileges.

--2. Check the current log mode of the CDB using the following SQL command:
  SELECT name, log_mode FROM v$database;

--3. Shut down the database cleanly
  SHUTDOWN IMMEDIATE;
--4. Start the database in mount mode
  STARTUP MOUNT;
--5. Enable archive logging for the CDB using the following SQL command:
  ALTER DATABASE ARCHIVELOG;
--6. Open the database
  ALTER DATABASE OPEN;
--7. Verify that archive logging is enabled by running the following SQL command:
  SELECT name, log_mode FROM v$database;
