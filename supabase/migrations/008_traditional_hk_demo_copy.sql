-- Convert existing demo copy to Traditional Chinese with a Hong Kong tone.
-- This keeps already-seeded rows in sync with the updated seed.sql source.

update profiles set
  display_name = 'Demo 買家',
  bio = 'Workshop demo 買家帳戶'
where id = '00000000-0000-0000-0000-000000000201';

update profiles set
  display_name = 'Felix 律師',
  bio = '香港執業律師，專注 SaaS／科技公司法律服務，8 年經驗'
where display_name = 'Felix 律师';

update profiles set
  display_name = 'Sarah 建築師',
  bio = '註冊建築師，香港大學建築系畢業，專注住宅及商業設計'
where display_name = 'Sarah 建筑师';

update profiles set
  display_name = 'Marcus 工程師',
  bio = '全棧工程師，8 年 React/Vue 經驗，曾任職騰訊'
where display_name = 'Marcus 工程师';

update profiles set
  display_name = 'Yuki 老師',
  bio = '日語教師，東京大學日語教育碩士，N1 滿分'
where display_name = 'Yuki 老师';

update profiles set
  display_name = '李同學',
  bio = '21days 學員，產品經理，正在學編程'
where display_name = '李同学';

update listings set title = 'SaaS 合約審閱', description = '專業審閱 SaaS 服務協議、訂閱合約，識別風險點並提供修改建議' where title = 'SaaS合同审查';
update listings set title = '股權激勵計劃法律意見', description = '審閱 ESOP／Vesting 協議合法性，配合香港公司法要求' where title = '股权激励计划法律意见';
update listings set title = '私隱政策撰寫', description = '符合 GDPR 及香港 PDPO 的私隱政策，3 日內交付' where title = '隐私政策撰写';
update listings set title = '融資法律盡調', description = 'A 輪前公司法律盡職調查，核查合約／IP／勞工法合規' where title = '融资法律尽调';
update listings set title = '住宅設計方案', description = '兩房／三房住宅平面圖 + 3D 效果圖，包含物料建議' where title = '住宅设计方案';
update listings set title = '商舖店面設計', description = '零售店舖／咖啡店室內設計，符合香港消防及建築條例' where title = '商铺店面设计';
update listings set title = '建築設計諮詢', description = '香港建築法規諮詢，分析 BCO 審批要點' where title = '建筑设计咨询';
update listings set title = '辦公室空間規劃', description = '200-500 sqft 辦公室布局方案，提升空間使用率' where title = '办公室空间规划';
update listings set title = '香港公司審計報告', description = '年度審計，符合香港會計準則，3 個工作周完成' where title = '香港公司审计报告';
update listings set title = '稅務籌劃諮詢', description = '香港利得稅豁免及合規建議，適合初創公司' where title = '税务筹划咨询';
update listings set title = '建築工程合規審查', description = '香港建築條例（BOVO）合規檢查，提交審批文件' where title = '建筑工程合规审查';
update listings set title = 'React 入門班', description = '8 節課由零開始上手 React + Hooks，包含代碼審閱' where title = 'React入门班';
update listings set title = 'Flutter App 訂製開發', description = '全棧協助開發 Flutter App，可交付 Web／iOS／Android demo 代碼' where title = 'Flutter App定制开发';
update listings set title = '代碼審閱服務', description = '專業工程師幫你 review 代碼，提供改進建議' where title = '代码审查服务';
update listings set title = 'Next.js 網站搭建', description = '用 Next.js + TailwindCSS 搭建你的作品集網站' where title = 'Next.js网站搭建';
update listings set title = 'API 設計與實作', description = 'REST/GraphQL API 設計及後端實作，使用 Node.js' where title = 'API设计与实现';
update listings set title = 'Logo 設計', description = '專業設計師打造品牌標識，交付 AI／PDF／SVG' where title = 'Logo设计';
update listings set title = 'UI/UX 設計方案', description = '手機 App UI 設計，包含 Figma 原始檔' where title = 'UI/UX设计方案';
update listings set title = '社交媒體配圖', description = 'Instagram／小紅書配圖模板，一套 10 張' where title = '社交媒体配图';
update listings set title = 'PPT 美化服務', description = '商業簡報專業美化，中英文均可' where title = 'PPT美化服务';
update listings set title = '商業計劃書', description = '專業 BP 撰寫，VC 格式，包含財務預測' where title = '商业计划书';
update listings set title = '公眾號文章代筆', description = '專業文案，聚焦科技／創業題材，包含 SEO 優化' where title = '公众号文章代笔';
update listings set title = '短片腳本', description = '抖音／小紅書短片腳本，15-60 秒，包含分鏡' where title = '短视频脚本';
update listings set title = '產品演示影片', description = 'App／網站演示影片，2 分鐘，包含配音及字幕' where title = '产品演示视频';
update listings set title = '影片剪輯服務', description = 'Raw footage 轉成精美短片，加入字幕及背景音樂' where title = '视频剪辑服务';
update listings set title = '日語 N3 備考班', description = '12 節課覆蓋 N3 語法 + 真題訓練，通過率 90%+' where title = '日语N3备考班';
update listings set title = '日語口語陪練', description = '1 對 1 日語口語練習，Zoom 網上上課，30 分鐘／節' where title = '日语口语陪练';
update listings set title = '日語商務電郵', description = '幫你撰寫日語商務電郵，符合日本商務禮儀' where title = '日语商务邮件';
update listings set title = '英文 CV 修改', description = '專業英文履歷修改，ATS 優化，2 個工作日交付' where title = '英文CV修改';
update listings set title = '普通話拼音教學', description = '普通話聲調糾正，講解拼音規則，適合留學生' where title = '普通话拼音教学';
update listings set title = 'Excel VBA 自動化', description = '用 VBA 幫你自動化重複性 Excel 任務' where title = 'Excel VBA自动化';
update listings set title = 'Notion 模板訂製', description = '按照你的工作流訂製 Notion 模板' where title = 'Notion模板定制';

update reviews set comment = 'Felix 非常專業，審完合約發現 3 個風險點，值得推薦！' where comment = 'Felix非常专业，审完合同发现3个风险点，强烈推荐！';
update reviews set comment = 'Sarah 的設計好有創意，完全超出預期，好滿意！' where comment = 'Sarah的设计很有创意，完全超出预期，很满意！';
update reviews set comment = 'Marcus 講得好清楚，8 節課帶我入門 React，多謝！' where comment = 'Marcus讲得很清楚，8节课带我入门React，感谢！';
update reviews set comment = 'Logo 設計得好靚，顏色配搭我好鍾意，改一次就滿意' where comment = 'Logo设计得很棒，颜色搭配很喜欢，修改一次就满意了';
update reviews set comment = 'Yuki 老師發音好標準，備考 N3 信心大增！' where comment = 'Yuki老师发音很标准，备考N3信心大增！';
update reviews set comment = '客人溝通清晰，回覆快，合作愉快！' where comment = '客户沟通清晰，反馈及时，合作愉快！';
update reviews set comment = '需求清晰，付款爽快，下次都願意合作' where comment = '需求清晰，付款爽快，下次还愿意合作';
update reviews set comment = '學員好認真學，功課完成度高' where comment = '学员很认真学，作业完成度高';
update reviews set comment = '溝通高效，對設計方向描述得好清楚' where comment = '沟通高效，对设计方向描述很清楚';
update reviews set comment = '準時上課，積極提問，效果好好' where comment = '准时上课，积极提问，效果很好';
update reviews set comment = '商業空間設計非常專業，完全符合我間咖啡店需要！' where comment = '商业空间设计非常专业，完全符合我的咖啡店需求！';
update reviews set comment = 'React 講得好有系統，終於搞懂 Hooks' where comment = 'React讲得很系统，终于搞懂了Hooks';
update reviews set comment = '合約審閱非常仔細，學到好多' where comment = '合同审查细致入微，学到很多';
update reviews set comment = '日語課好生動，口語進步明顯' where comment = '日语课很生动，口语进步明显';
update reviews set comment = '設計感好強，客人好鍾意！' where comment = '设计感很强，客户很喜欢！';
update reviews set comment = '代碼質素高，註解寫得清楚' where comment = '代码质量很高，注释写得清楚';
update reviews set comment = '設計符合消防規範，審批順利通過' where comment = '设计符合消防规范，审批顺利通过';
update reviews set comment = '法律意見好專業，融資談判用得上' where comment = '法律意见很专业，融资谈判用上了';
update reviews set comment = 'N3 備考課程體系完整，性價比高' where comment = 'N3备考课程体系完整，性价比高';
