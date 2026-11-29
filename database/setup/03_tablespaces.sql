--MUTABOBA_Elois_20252sen241_grpB_F.R.I.D.A.Y


create tablespace friday_data
datafile '/opt/oracle/oradata/XE/b_20252sen241_elois_friday_db/friday_data01.dbf'
size 100M 
autoextend ON NEXT 10M maxsize 1G;

create tablespace friday_index
datafile '/opt/oracle/oradata/XE/b_20252sen241_elois_friday_db/friday_idx01.dbf'
size 50M
autoextend ON NEXT 10M maxsize 500M;

create temporary tablespace friday_temp
TEMPFILE '/opt/oracle/oradata/XE/b_20252sen241_elois_friday_db/friday_temp01.dbf'
  SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

alter user elois_admin default tablespace friday_data temporary tablespace friday_temp
quota unlimited on friday_data
quota unlimited on friday_idx

SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'ELOIS_ADMIN';