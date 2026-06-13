-- Convert runtime demo profile names that may have been created with auth IDs.

update profiles set
  display_name = 'Demo 買家',
  bio = coalesce(nullif(bio, ''), 'Workshop demo 買家帳戶')
where display_name = 'Demo 买家';
