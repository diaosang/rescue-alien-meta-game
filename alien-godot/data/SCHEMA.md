# 数据文件结构（自动生成）

放置路径：`Assets/Resources/Data/`；读取：`Resources.Load<TextAsset>("Data/<文件名不含扩展名>")` + Newtonsoft.Json。
所有 ID 与策划案一致；文案字段即玩家可见文字（已去掉文档里的颜色标注）。

## actions.json

行动卡定义（6.1）

顶层：array，24 项。元素字段：

- `id`: string
- `name`: string
- `location`: string
- `turns`: int
- `segment`: string
- `minStage`: string
- `cost`: string
- `gain`: string
- `skill`: string
- `output`: string
- `micro`: string
- `tags`: array[2]

## buyers.json

12 位外星买家（8.6）

顶层：array，12 项。元素字段：

- `id`: string
- `name`: string
- `role`: string
- `voice`: string
- `wants`: string

## constants.json

全局常量、阶段、时段、季节、年租、考核、五维、专长、情绪、天赋、性格轴、名词表（第 2、4、5 章）

顶层：object，12 个键：

- `const`: object
  - `TURNS_PER_DAY`: int
  - `DAYS_PER_YEAR`: int
  - `PROLOGUE_AGE`: int
  - `START_AGE`: int
  - `LAST_MAIN_DAY`: int
  - `CEREMONY_DAY`: int
  - `START_MONEY`: int
  - `STAT_MAX`: int
  - `STAT_GRADE_STEP`: int
  - `SKILL_MAX_LV`: int
  - `SKILL_EXP_PER_LV`: int
  - `STAMINA_MAX_CHILD_TEEN`: int
  - `STAMINA_MAX_YOUTH_ADULT`: int
  - `MOOD_MAX`: int
  - `MOOD_LOW`: int
  - `MOOD_DAY_START_TARGET`: int
  - `FATIGUE_STAMINA`: int
  - `TRUST_START`: int
  - `CLOSENESS_START`: int
  - `ORDER_PUBLIC_SLOTS`: int
  - `ORDER_HOLD_LIMIT`: int
  - `ORDER_INSERT_TURNS`: array[3]
  - `ORDER_INSERT_CHANCE`: float
  - `ORDER_REFRESH_COST`: int
  - `REPUTATION_START`: int
  - `RANDOM_EVENT_TURNS`: array[3]
  - `RANDOM_NOTHING_WEIGHT`: int
  - `BIG_EVENT_PER_DAY`: int
  - `BIG_EVENT_COOLDOWN_TURNS`: int
  - `EVENT_REPEAT_COOLDOWN_DAYS`: int
  - `MIRACLE_CULT`: int
  - `MIRACLE_REBEL`: int
  - `MIRACLE_GOD`: int
  - `PLANET_PRICE`: int
  - `BUYOUT_RATE`: float
  - `POP_CAP`: int
  - `RESTOCK_DELAY_DAYS`: int
  - `PLAY_SPEED_SEC_1X`: float
  - `PLAY_SPEED_SEC_3X`: float
- `stages`: array[5]
  - `id`: string
  - `name`: string
  - `days`: string
  - `age`: string
  - `dailyCost`: int
  - `staminaMax`: int
- `segments`: array[5]
  - `id`: string
  - `name`: string
  - `turns`: string
- `seasons`: array[4]
  - `id`: string
  - `name`: string
- `rent`: array[10]
  - `day`: int
  - `ageAfter`: int
  - `rent`: int
- `audits`: array[2]
  - `id`: string
  - `day`: int
  - `name`: string
  - `rule`: string
- `stats`: array[5]
  - `id`: string
  - `name`: string
  - `desc`: string
- `skills`: array[6]
  - `id`: string
  - `name`: string
- `emotions`: array[8]
  - `id`: string
  - `name`: string
  - `effect`: string
- `talents`: array[10]
  - `id`: string
  - `name`: string
  - `effect`: string
- `personality`: array[6]
  - `id`: string
  - `poles`: string
  - `effect`: string
- `glossary`: array[42]
  - `term`: string
  - `code`: string
  - `desc`: string

## endings.json

成人礼最终选项、12 个结局、个人与感情结局（第 14 章）

顶层：object，4 个键：

- `finalOptions`: array[9]
  - `text`: string
  - `cond`: string
  - `ending`: string
- `endings`: array[12]
  - `id`: string
  - `name`: string
  - `forced`: bool
  - `cond`: string
  - `text`: array[3]
- `personal`: array[11]
  - `job`: string
  - `cond`: string
  - `text`: string
- `relation`: array[5]
  - `type`: string
  - `cond`: string
  - `text`: string

## events.json

全部事件：主线、故事线、节庆、随机、补充（第 11 章）。story/step 表示所属故事线

顶层：array，117 项。元素字段：

- `id`: string
- `kind`: string
- `trigger`: string
- `cond`: string
- `once`: bool
- `big`: bool
- `weight`: int
- `tip`: int
- `story`: string
- `step`: int
- `lines`: array[4]
  - 元素：
    - `speaker`: string
    - `text`: string
- `choices`: array[0]
- `after`: string

## items.json

物品定义（6.2）

顶层：array，16 项。元素字段：

- `id`: string
- `name`: string
- `type`: string
- `source`: string
- `rule`: string

## lines.json

TA 文案库：行动反应、小互动、回信、日记、生日、邮件、跳帧、天象、第一次、升档、点击、成人礼等（第 12、14 章）

顶层：object，26 个键：

- `reactions`: array[21]
  - `action`: string
  - `Child`: object
    - `GOOD`: string
    - `LOW`: string
  - `Teen`: object
    - `GOOD`: string
    - `LOW`: string
  - `Youth`: object
    - `GOOD`: string
    - `LOW`: string
- `prologue`: array[6]
  - `action`: string
  - `text`: string
- `cog3`: array[8]
  - `action`: string
  - `text`: string
- `will`: array[10]
  - `type`: string
  - `Child`: string
  - `Teen`: string
  - `Youth`: string
- `postscripts`: array[8]
  - `id`: string
  - `text`: string
  - `effect`: string
  - `replyChild`: string
  - `replyTeen`: string
  - `replyYouth`: string
  - `unlock`: string
- `suHints`: array[6]
  - `cond`: string
  - `text`: string
- `birthdays`: array[10]
  - `age`: int
  - `line`: string
  - `photo`: string
- `mails`: array[15]
  - `id`: string
  - `when`: string
  - `title`: string
  - `body`: string
- `skip`: array[8]
  - `key`: string
  - `text`: string
- `diary`: array[15]
  - `tag`: string
  - `Child`: string
  - `Teen`: string
  - `Youth`: string
- `worklog`: array[7]
  - `type`: string
  - `format`: string
- `tipMessages`: array[8]
- `sky`: array[6]
  - `sky`: string
  - `Child`: string
  - `Teen`: string
  - `Youth`: string
- `observations`: array[16]
  - `key`: string
  - `text`: string
  - `trigger`: string
- `reactions2`: array[21]
  - `action`: string
  - `Child`: object
    - `GOOD`: string
    - `LOW`: string
  - `Teen`: object
    - `GOOD`: string
    - `LOW`: string
  - `Youth`: object
    - `GOOD`: string
    - `LOW`: string
- `micro`: array[50]
  - `action`: string
  - `option`: string
  - `effect`: string
  - `line`: string
- `noteReplies`: array[14]
  - `tag`: string
  - `Child`: string
  - `Teen`: string
  - `Youth`: string
- `diary2`: array[15]
  - `tag`: string
  - `Child`: string
  - `Teen`: string
  - `Youth`: string
- `firstTimes`: array[14]
  - `flag`: string
  - `trigger`: string
  - `line`: string
- `gradeUp`: array[5]
  - `stat`: string
  - `D`: string
  - `C`: string
  - `B`: string
  - `A`: string
  - `S`: string
- `skillMilestones`: array[6]
  - `skill`: string
  - `lv5`: string
  - `lv8`: string
  - `lv10`: string
- `emotionIdle`: array[8]
  - `emotion`: string
  - `Child`: string
  - `Teen`: string
  - `Youth`: string
- `clickTier`: array[3]
  - `tier`: string
  - `Child`: string
  - `Teen`: string
  - `Youth`: string
- `memoryTails`: array[7]
  - `cond`: string
  - `text`: string
- `ceremonySlots`: array[5]
  - `slot`: int
  - `plan`: string
  - `line`: string
- `finalPrelines`: array[9]
  - `option`: string
  - `high`: string
  - `mid`: string
  - `low`: string

## locations.json

地点定义；最后一项为森林探险三回合流程（6.3、6.4）

顶层：array，11 项。元素字段：

- `id`: string
- `name`: string
- `open`: string
- `residents`: string
- `actions`: string
- `findables`: string

## order_followups.json

订单交付/拒绝/过期/回声来信（8.8）

顶层：object，39 个键：

- `ORD_G01`: object
- `ORD_G02`: object
- `ORD_G03`: object
- `ORD_G04`: object
- `ORD_G05`: object
- `ORD_G06`: object
- `ORD_G07`: object
- `ORD_G08`: object
- `ORD_C01`: object
- `ORD_C02`: object
- `ORD_C03`: object
- `ORD_C04`: object
- `ORD_C05`: object
- `ORD_C06`: object
- `ORD_C07`: object
- `ORD_C08`: object
- `ORD_C09`: object
- `ORD_C10`: object
- `ORD_T01`: object
- `ORD_T02`: object
- `ORD_T03`: object
- `ORD_T04`: object
- `ORD_T05`: object
- `ORD_T06`: object
- `ORD_T07`: object
- `ORD_T08`: object
- `ORD_T09`: object
- `ORD_T10`: object
- `ORD_Y01`: object
- `ORD_Y02`: object
- `ORD_Y03`: object
- `ORD_Y04`: object
- `ORD_Y05`: object
- `ORD_Y06`: object
- `ORD_Y07`: object
- `ORD_Y08`: object
- `ORD_Y09`: object
- `ORD_Y10`: object
- `ORD_DEBT`: object

每个订单 ID 下的字段（通用单只有 deliver 数组）：
  - `deliver`: string
  - `reject`: string
  - `expire`: string
  - `later`: array[1]

## orders.json

39 张订单（8.7）

顶层：array，39 项。元素字段：

- `id`: string
- `buyer`: string
- `type`: string
- `vis`: string
- `repeat`: bool
- `title`: string
- `text`: string
- `cond`: string
- `deliver`: string
- `price`: string
- `deadline`: string
- `on_deliver`: string
- `on_fail`: string

## resident_lines.json

居民台词库：关系分档、阶段、气泡、问问本人、议论、送礼、年鉴、天象（第 13 章）

顶层：object，21 个键：

- `RES_SU`: object
- `RES_KUI`: object
- `RES_QIN`: object
- `RES_YAN`: object
- `RES_FANG`: object
- `RES_LIU`: object
- `RES_NUOMI`: object
- `RES_GUI`: object
- `RES_LINJIAN`: object
- `RES_YE`: object
- `RES_CHENDA`: object
- `RES_DOUDOU`: object
- `RES_JIAOJIAO`: object
- `RES_WEN`: object
- `RES_BAI`: object
- `RES_LUO`: object
- `RES_BIAO`: object
- `RES_LILIAN`: object
- `RES_LAOHUI`: object
- `RES_AJIU`: object
- `RES_XIAOYA`: object

每个居民 ID 下的字段：
  - `tiers`: object
    - `stranger`: array[2]
    - `familiar`: array[2]
    - `close`: array[2]
    - `dislike`: array[2]
  - `by_stage`: object
  - `bubbles`: object
    - `Orange`: string
    - `Blue`: string
    - `Pink`: string
    - `Gray`: string
    - `Gold`: string
  - `ask`: string
  - `ask_low`: string
  - `gossip`: array[2]
  - `gift`: object
    - `likes`: array[3]
    - `dislikes`: array[1]
    - `like_line`: string
    - `dislike_line`: string
  - `yearbook`: object
    - `alive`: string
    - `gone`: string
  - `sky`: string

## residents.json

21 名居民基础设定与日程（7.2、7.3）

顶层：array，21 项。元素字段：

- `id`: string
- `name`: string
- `age`: int
- `gender`: string
- `role`: string
- `schedule`: array[4]
- `traits`: array[3]
- `secret`: string
- `want`: string
- `alienTag`: string
- `romanceable`: bool
- `greetLine`: string
- `idleLine`: string

## scenes.json

场景对白：考核、拍卖、拉拉私信、上司突击、弹幕、八卦（11.5）

顶层：object，10 个键：

- `AUDIT_CHILD_PASS`: array[7]
- `AUDIT_CHILD_FAIL`: array[6]
- `AUDIT_TEEN_PASS`: array[5]
- `AUDIT_TEEN_FAIL`: array[5]
- `AUDIT_TEEN_DARK`: array[7]
- `AUCTION`: array[13]
- `LALA_MSGS`: array[8]
- `BOSS_VISIT_RANDOM`: array[3]
- `DUDU_LIVE`: array[20]
- `TOWN_GOSSIP`: array[16]

## shop.json

商店物品（9.3）

顶层：array，12 项。元素字段：

- `id`: string
- `name`: string
- `price`: int
- `effect`: string

## sky.json

天象干预（9.4）

顶层：array，8 项。元素字段：

- `id`: string
- `name`: string
- `price`: int
- `effect`: string
- `miracle`: int

## story.json

10 条居民故事线步骤与结局、4 个节庆规则（4.8、10.4）

顶层：object，2 个键：

- `storylines`: array[10]
  - `id`: string
  - `name`: string
  - `cast`: array[4]
  - `summary`: string
  - `steps`: array[5]
    - 元素：
      - `step`: int
      - `event`: string
      - `cond`: string
      - `note`: string
  - `endings`: array[3]
    - 元素：
      - `id`: string
      - `cond`: string
      - `result`: string
  - `orders`: array[1]
- `festivals`: array[4]
  - `id`: string
  - `name`: string
  - `season`: string
  - `turns`: string
  - `loc`: string
  - `activity`: string
  - `by_stage`: object
    - `Child`: string
    - `Teen`: string
    - `Youth`: string

## systems.json

天气、节庆调度、气泡、送礼、补货、派系、名气、拍卖、成就、设置、音频、边界情况、数值预期、本地化 key、调试、flag 索引

顶层：object，18 个键：

- `weather`: array[4]
  - `season`: string
  - `odds`: string
  - `fixed`: string
- `weatherRules`: array[5]
- `festivalSchedule`: array[4]
  - `id`: string
  - `name`: string
  - `when`: string
  - `loc`: string
- `festivalRules`: array[4]
- `bubbleRules`: array[5]
  - `step`: string
  - `rule`: string
- `giftRules`: array[4]
- `restock`: array[4]
- `factions`: array[3]
  - `name`: string
  - `cond`: string
  - `members`: string
  - `behavior`: string
- `fame`: array[8]
  - `source`: string
  - `delta`: string
- `auction`: array[4]
- `achievements`: array[20]
  - `id`: string
  - `name`: string
  - `cond`: string
- `settings`: array[10]
  - `option`: string
  - `values`: string
- `audio`: array[13]
  - `asset`: string
  - `desc`: string
- `edgeCases`: array[12]
  - `case`: string
  - `rule`: string
- `balance`: array[5]
  - `point`: string
  - `expect`: string
  - `note`: string
- `locKeys`: array[7]
  - `kind`: string
  - `fmt`: string
- `debug`: array[6]
- `flags`: array[133]
  - `flag`: string
  - `usedIn`: string

## ui.json

UI 字符串表 key → 文本（12.15）

顶层：object，48 个键：

- `ui_title_start`: string
- `ui_title_continue`: string
- `ui_title_settings`: string
- `ui_content_warning`: string
- `ui_name_prompt`: string
- `ui_sign_prompt`: string
- `ui_create_anchor`: string
- `ui_note_title`: string
- `ui_slot_free`: string
- `ui_slot_claimed`: string
- `ui_btn_run`: string
- `ui_btn_step`: string
- `ui_btn_pause`: string
- `ui_speed_1x`: string
- `ui_speed_3x`: string
- `ui_tab_orders`: string
- `ui_tab_notebook`: string
- `ui_tab_profile`: string
- `ui_tab_map`: string
- `ui_tab_shop`: string
- `ui_tab_sky`: string
- `ui_order_accept`: string
- `ui_order_reject`: string
- `ui_order_deliver`: string
- `ui_order_ask`: string
- `ui_order_refresh`: string
- `ui_order_refresh_paid`: string
- `ui_order_hold_full`: string
- `ui_irrev_title`: string
- `ui_irrev_body`: string
- `ui_irrev_confirm`: string
- `ui_irrev_wait`: string
- `ui_irrev_cancel`: string
- `ui_bargain_title`: string
- `ui_bargain_yes`: string
- `ui_bargain_insist`: string
- `ui_bargain_switch`: string
- `ui_dayend_title`: string
- `ui_rent_due`: string
- `ui_debt_warn`: string
- `ui_skip`: string
- `ui_birthday`: string
- `ui_final_title`: string
- `ui_save_done`: string
- `ui_autosave`: string
- `ui_backup_irrev`: string
- `ui_obs_new`: string
- `ui_profile_value`: string
