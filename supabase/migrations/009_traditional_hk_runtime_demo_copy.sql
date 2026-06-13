-- Convert demo rows created during browser walkthroughs.

update listings set
  title = 'AI 項目代碼 Review',
  description = '幫 21days 學員檢查 Flutter/Supabase demo 的架構、RLS、訂單狀態機，並提供上線前修改建議。'
where title = 'AI 项目代码 Review';

update profiles set
  display_name = 'Demo 雙角色',
  bio = 'Workshop demo 刊登及購買服務帳戶'
where display_name = 'Demo 双角色';
