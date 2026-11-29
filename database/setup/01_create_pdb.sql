--MUTABOBA_Elois_20252sen241_grpB_F.R.I.D.A.Y

CREATE PLUGGABLE DATABASE b_20252sen241_elois_friday_db
  ADMIN USER elois_admin IDENTIFIED BY "3LO15"
  FILE_NAME_CONVERT = (
    '/opt/oracle/oradata/XE/pdbseed/',
    '/opt/oracle/oradata/XE/b_20252sen241_elois_friday_db/'
  );

  alter pluggable database b_20252sen241_elois_friday_db open;
  ALTER PLUGGABLE DATABASE b_20252sen241_elois_friday_db SAVE STATE;
