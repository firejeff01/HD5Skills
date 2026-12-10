<#
.SYNOPSIS
  派發 SA／實作（backend、frontend 等，見 .claude/workflow.json）／QA 前的唯讀檢查（hd5-grill skill；功能地圖 hd5-verify；路線 AGENTS.md「案件路線」）。

.DESCRIPTION
  0. 路線閘（2026-11-23 新增，-Role sa 與下游）：
     建案時主對話在 case_spec_content/spec_001.md 寫「路線：<四角色｜PM 端已完成｜小問題>，理由：…」。
       四角色        pm → sa → qa（計畫＋Red）→ 實作代理（workflow.json 的 implementers）→ qa（驗證與報告）全派
       PM 端已完成   工單附 PM 端 pm agent 產物；主對話檢查後從 sa-expert 開始派
       小問題        沒有 PM 文件的小問題／緊急 bug：先派 sa-expert 盤查，產出 sa/bug-analysis.md，再派 PG
     沒寫路線 ⇒ exit 8；寫了路線又帶 -Skip ⇒ exit 9（三條路線都不准跳步）。
     同一行要寫「高風險：是｜否」（資料模型／權限／跨模組／正式站資料修正＝是），沒寫 ⇒ exit 11。
  1b. 對抗輪閘（高風險：是，-Role 實作角色|qa）：要有 sa/adversarial-review*.md，含「對抗結論：」且問題都處理完
     （已拍板／已查證／已轉單／已修正，或「無問題」）⇒ 否則 exit 11。依據：#884 的 SA 寫錯 SQL 到執行時才撞到。
     為什麼：使用者原本理解「下達任務後由主對話判斷派哪個 agent」，量測（9 月起角色代理只派 6 次）顯示判斷沒有被執行。
  1. 質詢閘：
     四角色／PM 端已完成：上一階段（SA 看 pm/、其他看 sa/）要有 grill-*.md，且至少一份含終止標記（已拍板／已查證／已轉單）。
     小問題：-Role sa 不需要 pm/；-Role 實作角色|qa 要有 sa/bug-analysis*.md，含「原因／影響範圍／同類位置／修法」四節
             與終止標記（已拍板／已查證／已轉單，或「待決事項：無」）——緊急也不例外（exit 10）。
  1a. 待拍板閘（2026-11-24，僅 -Role 實作角色|qa；-Skip 時一起跳過）：
     pm/grill-*.md、sa/grill-*.md 裡還有一行寫「待拍板」或「[待確認]」，而且同一行沒有標「已轉單」、後面也沒接「已拍板／已查證」⇒ exit 12。
     依據：試跑時 SA 的 grill 檔還有待拍板題，舊閘只看「有終止標記」照樣放行（hd5-grill 第六節：未拍板題不得當定案）。
     「待拍板：無」「待拍板 0 題」這類總結行不算。
  1b'. PM 問卷回收閘（2026-11-24，路線＝PM 端已完成，-Role sa 與下游）：
     pm/ 或 case_spec_content/attachments/ 有 spec_*_r*.html（需求問卷）⇒ pm/ 或 case_spec_content/（含子資料夾）要有對應的
     <同名>_answer*.html，缺 ⇒ exit 13。依據：試跑時 pm.zip 的 grill 檔一複製進來閘就過，問卷有沒有回收完全沒驗。
  0'. 外部系統宣告（2026-11-25，-Role sa 與下游；-SkipRoute 時略過）：spec_*.md 該寫「外部系統：有｜無」，
     路線那一行（建議：路線：…，高風險：…，外部系統：無，理由：…）或另起一行都可以；沒寫 ⇒ 警告（不擋）。
  1c. 外部系統樣本（外部系統：有，-Role 實作角色|qa）：sa/external-samples.md 要有樣本表（表頭含「變化」「真實樣本」）、
     至少一列、每列「真實樣本」有值或寫「待提供（誰）」⇒ 否則警告（不擋）。依據：#2164 R1 只用一個真實電號測。
  1d. 驗收回合（-Role 實作角色|qa；-Skip 時一起跳過）：qa/rework-log.md 有處理類別＝新規則的輪次 R{k} ⇒
     pm/ 或 sa/ 的 grill-*.md 要有標題含「驗收回合」與 R{k} 的小節，內有已拍板／已查證／已轉單且沒有待拍板行（同 exit 12 判定）
     ⇒ 否則警告（不擋）。依據：#2164 R3／R4 新規則照自己理解做，又退一輪。
  1f. 逃逸（2026-11-28，路線＝小問題，-Role 實作角色|qa）：sa/bug-analysis*.md 要寫「逃逸：是，來源 #NNN」或「逃逸：否（理由）」⇒ 否則警告（不擋）。
  1g. 前提檢查（2026-11-28，-Role 實作角色|qa；-Skip 時一起跳過）：qa/rework-log.md 同一根因類別（新需求除外）出現在兩輪以上 ⇒
     要有一行「前提檢查 R{最近那一輪}：…」⇒ 否則警告（不擋）。
  1e. 設計形狀（2026-11-28，路線＝四角色／PM 端已完成，-Role 實作角色|qa；-Skip 時一起跳過）：sa/grill-*.md 要有標題含「設計形狀」的小節，
     內有已拍板／已查證／已轉單或 N/A ⇒ 否則警告（不擋）。依據：hd5-grill 第三節第十分支只寫在 skill，子代理很少讀 skills。
  1h. 雛形畫面（2026-12-10，-Role 實作角色|qa；-Skip 時一起跳過）：需求有雛形（spec_*.md 提到雛形／雛型／示意圖／理想圖／mockup／prototype，
     或 case_spec_content/（不含 related/）、pm/ 有這類檔名；spec 寫「雛形：無」視為沒有）⇒ sa/prototype-screens.md 要有表頭含「雛形出處」「分類」的表、
     至少一列、每列分類是 本單做／別單做／拍板不做 ⇒ 否則警告（不擋）。依據：ISRM #1122 SA 與派工單都沒引用雛形，手測退兩次。
  2. 功能地圖閘（2026-11-22，僅 -Role 實作角色|qa）：
     - 本案動到的功能要標成 `@功能:<編號>`，可寫在：sa/*.feature、sa/*.md（小問題路線的 bug-analysis）、
       case_spec_content/spec_*.md、pg/*.md。
     - 每個編號都要在 AI_Service/verify/features/<編號>.md 存在，且整份地圖合格（verify-map-check 同一套規則）。
  跳過：
     -SkipRoute "理由"        不檢查路線（本規則生效前已進行中的舊案、純工具案）；此時 -Skip 照舊可用
     -Skip                    只跳過質詢閘，且只在 -SkipRoute 時允許；🔴 功能地圖閘照跑
     -SkipFeatureMap "理由"   只跳過功能地圖閘（純工具／無使用者功能）

.EXAMPLE
  & ./validate-grill-gate.ps1 -Role backend -CasePath AI_Service/spec/<案名>
  & ./validate-grill-gate.ps1 -Role backend -CasePath AI_Service/spec/<舊案> -SkipRoute "11-23 前已進 PG" -Skip
  exit 碼：0 通過｜1 角色不認得｜2～4 質詢紀錄｜5～7 功能地圖｜8 沒寫路線｜9 有路線又 -Skip｜10 小問題缺 SA 分析｜
           11 沒標高風險或高風險缺對抗輪｜12 grill 紀錄還有待拍板題｜13 PM 問卷沒有回收答覆
           警告（不改 exit 碼，stdout 印「grill-gate 警告：…」）：沒寫外部系統｜外部系統＝有但樣本表缺或不齊｜新規則退回缺驗收回合質詢｜SA 缺設計形狀小節｜需求有雛形但缺畫面清單或分類沒定｜小問題沒寫逃逸｜同一根因連兩輪沒寫前提檢查
#>
[CmdletBinding()]
param(
    # pm｜sa｜qa｜實作角色（workflow.json 的 implementers[].gateRole，IMOCore＝backend｜frontend；
    # 舊名 csharp｜vue3 過渡期當別名，2026-11-23 改名）
    [Parameter(Mandatory = $true)]
    [string]$Role,

    [Parameter(Mandatory = $true)]
    [string]$CasePath,

    [switch]$Skip,

    [string]$SkipFeatureMap,

    [string]$SkipRoute,

    # 測試用：指定功能地圖根目錄（預設＝CasePath 往上兩層的 verify/，即 AI_Service/verify）
    [string]$VerifyRoot
)

# stdout 一律 UTF-8（2026-11-28 king_wu 回報：從 Git Bash 用 pwsh -File 跑時，主控台是系統字碼頁 cp950，中文路線值變亂碼；
# hook 與 Codex 都用 UTF-8 解讀這支的輸出）。不帶 BOM，避免第一行多出 BOM 字元。
try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding $false } catch { }

$resolvedCase = Resolve-Path -LiteralPath $CasePath -ErrorAction Stop

# ── 角色（通用化 2026-11-23）：實作角色由專案 .claude/workflow.json 決定，不寫死 csharp／vue3 ──
# 設定檔：從案子往上找 .claude/workflow.json（案子在哪個專案就用哪個專案的設定），找不到再從本檔位置找（_hd5-locate.ps1）
$locate = Join-Path $PSScriptRoot '_hd5-locate.ps1'
if (-not (Test-Path -LiteralPath $locate)) { $locate = Join-Path $PSScriptRoot '..\..\..\..\agent\scripts\_hd5-locate.ps1' }
$wf = $null
if (Test-Path -LiteralPath $locate) {
    . $locate
    # 只用 Workflow，不需要 git 前綴（-NoGit；舊版 _hd5-locate 沒有這個參數就照舊呼叫）
    $noGit = @{}; if ((Get-Command Get-HD5Project).Parameters.ContainsKey('NoGit')) { $noGit['NoGit'] = $true }
    $proj = Get-HD5Project -Start $resolvedCase.Path @noGit
    if (-not $proj.Workflow) { $proj = Get-HD5Project -Start $PSScriptRoot @noGit }
    $wf = $proj.Workflow
}
# 結案前（-Role close，2026-11-29 使用者拍板）：照 qa 的檢查跑（功能地圖除外，那是開工前的輸入），
# 還沒修掉、也沒記進 <案子>/gate-warnings.md 的警告 ⇒ exit 17。工單閘改待驗收／驗收完成、上傳結案報告時自動跑；沒有工單系統時 hd5-case-report 寫報告前跑
$closing = $Role -eq 'close'
if ($closing) { $Role = 'qa' }
$implRoles = @{}   # 名稱（含別名）→ 正式 gateRole
if ($wf -and $wf.implementers) {
    foreach ($i in @($wf.implementers)) {
        $implRoles[[string]$i.gateRole] = [string]$i.gateRole
        foreach ($a in @($i.gateAliases)) { if ($a) { $implRoles[[string]$a] = [string]$i.gateRole } }
    }
} else {
    $implRoles = @{ backend = 'backend'; frontend = 'frontend'; csharp = 'backend'; vue3 = 'frontend' }
}
if ($Role -notin @('pm', 'sa', 'qa') -and -not $implRoles.ContainsKey($Role)) {
    Write-Error "GRILL_GATE=fail role=$Role：不認得的角色。可用 pm｜sa｜qa｜$(@($implRoles.Keys | Sort-Object) -join '｜')（實作角色見 .claude/workflow.json）"
    exit 1
}
if ($implRoles.ContainsKey($Role)) { $Role = $implRoles[$Role] }
$isDownstream = $Role -notin @('pm', 'sa')   # 實作角色或 qa：要過對抗輪閘與功能地圖閘

if ($Role -eq 'pm') {
    Write-Output "GRILL_GATE=pass role=pm reason=first-stage"
    exit 0
}

# 共用解析（樣本對照表、退回紀錄、功能地圖）：_verify-map-lib.ps1
$vlib = Join-Path $PSScriptRoot '_verify-map-lib.ps1'   # HD5Skills：同一個 tools 資料夾
if (-not (Test-Path -LiteralPath $vlib)) { $vlib = Join-Path $PSScriptRoot '..\..\..\..\agent\scripts\_verify-map-lib.ps1' }   # IMOCore 舊位置
if (Test-Path -LiteralPath $vlib) { . $vlib }
function Assert-VerifyLib([string]$what) {
    if (-not (Get-Command Get-ReworkLog -ErrorAction SilentlyContinue)) {
        Write-Error "GRILL_GATE=fail role=$Role lib: $what 要用 _verify-map-lib.ps1，但找不到（$vlib）或版本太舊。請重新安裝 HD5 工具（不放行）"
        exit 1
    }
}

# 警告（2026-11-25 使用者拍板）：外部系統宣告、樣本表、驗收回合是需求溝通與人工步驟，程式碰不到，擋了容易被敷衍或繞過；
# 照樣判斷，但只印「grill-gate 警告：…」（hook 放行訊息會帶出），exit 碼照舊。真正的防線在產品程式層的測試。
$gateWarnings = @()

# 待拍板行（exit 12 與驗收回合警告共用）：有「待拍板」或「[待確認]」，沒標已轉單、不是總結行、同一行後面也沒接已拍板／已查證
function Test-PendingLine([string]$line) {
    $pm = [regex]::Matches($line, '待拍板|[\[［]\s*待確認\s*[\]］]')
    if ($pm.Count -eq 0) { return $false }
    if ($line -match '已轉單') { return $false }                                       # 轉給非工程角色＝合法終止狀態
    if ($line -match '待拍板\S{0,2}\s*[:：]?\s*(無|0\s*題|0\s*$)') { return $false }      # 「待拍板：無」「待拍板題 0 題」之類的總結行
    # 表格的統計列（2026-11-28 king_wu 回報）：某格是題數類標籤（待拍板題／題數／項數），下一格是 無／0 ⇒ 總結行。
    # 只寫「待拍板」的格是某一題的狀態（例 | Q-07 | 待拍板 | 無 |＝這題還沒答），照樣算待拍板。
    if ($line.TrimStart().StartsWith('|')) {
        $cells = @($line.Trim().Trim('|') -split '\|' | ForEach-Object { $_.Trim() })
        for ($i = 0; $i -lt $cells.Count - 1; $i++) {
            if ($cells[$i] -match '^待拍板(題數?|項數?|數)\s*[:：]?$' -and $cells[$i + 1] -match '^(無|0|0\s*[題項])$') { return $false }
        }
    }
    $last = $pm[$pm.Count - 1]
    if ($line.Substring($last.Index + $last.Length) -match '已拍板|已查證') { return $false }   # 同一行後面已收斂（例：建議 A [待確認] → 已拍板 A）
    return $true
}

# ── 0. 路線閘 ───────────────────────────────────────────────────────────
$route = ''
$routeLine = ''
$risk = ''
$external = ''
$routeNote = ''
if (-not [string]::IsNullOrWhiteSpace($SkipRoute)) {
    $routeNote = "route=skip reason=$SkipRoute"
} else {
    foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'case_spec_content') -Filter 'spec_*.md' -File -ErrorAction SilentlyContinue)) {
        $m = [regex]::Match((Get-Content -Raw -LiteralPath $f.FullName -Encoding UTF8), '(?m)^[\s>*-]*\**路線\**\s*[:：]\s*\**\s*(四角色|PM\s*端已完成|小問題)[^\r\n]*')
        if ($m.Success) { $route = ($m.Groups[1].Value -replace '\s', ''); $routeLine = $m.Value; break }
    }
    if (-not $route -and $closing) {
        # 舊案（本規則生效前建的、沒寫路線）：派代理時本來就用 -SkipRoute，那些警告不會出現 ⇒ 結案不查，不讓 exit 8 擋住舊案結案
        Write-Output "GRILL_GATE=pass role=close route=none（舊案沒寫路線，結案不查警告）"
        exit 0
    }
    if (-not $route) {
        Write-Error ("GRILL_GATE=fail role=$Role route: case_spec_content/spec_001.md 沒有寫路線。建案時主對話要寫一行「路線：四角色｜PM 端已完成｜小問題，理由：…」" +
            "（判斷規則見 AGENTS.md「案件路線」）。本規則生效前已進行中的舊案才用 -SkipRoute ""理由""")
        exit 8
    }
    if ($Skip) {
        Write-Error "GRILL_GATE=fail role=$Role route=$($route)：有寫路線就不准 -Skip（三條路線都不跳步）。小問題請走「小問題」路線（先派 sa-expert 盤查）；確定是舊案才用 -SkipRoute ""理由"""
        exit 9
    }
    # 高風險（2026-11-23 使用者拍板：只在高風險案做對抗輪）：同一行要寫「高風險：是｜否」，判斷結果要留下來
    $riskM = [regex]::Match($routeLine, '高風險\**\s*[:：]\s*\**\s*(是|否)')
    if (-not $riskM.Success) {
        Write-Error ("GRILL_GATE=fail role=$Role risk: 路線那一行沒寫「高風險：是｜否」。資料模型／權限／跨模組／正式站資料修正＝是" +
            "（是 ⇒ SA 之後、派 PG 前要跑對抗輪，見 AGENTS.md「案件路線」）")
        exit 11
    }
    $risk = $riskM.Groups[1].Value
    $routeNote = "route=$route risk=$(if ($risk -eq '是') { 'high' } else { 'low' })"
    # 外部系統（2026-11-25，#2164 R1 樣本不足）：建案時就要判斷「有沒有串外部系統」，寫在路線那一行（建議）或另起一行「外部系統：有｜無」
    $extM = [regex]::Match($routeLine, '外部系統\**\s*[:：]\s*\**\s*(有|無)')
    if (-not $extM.Success) {
        foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'case_spec_content') -Filter 'spec_*.md' -File -ErrorAction SilentlyContinue)) {
            $extM = [regex]::Match((Get-Content -Raw -LiteralPath $f.FullName -Encoding UTF8), '(?m)^[\s>*-]*\**外部系統\**\s*[:：]\s*\**\s*(有|無)')
            if ($extM.Success) { break }
        }
    }
    if (-not $extM.Success) {
        $gateWarnings += "外部系統：spec_001.md 沒寫「外部系統：有｜無」（抓網頁、呼叫對方 API、讀對方產的檔案＝有；有 ⇒ SA 列 sa/external-samples.md 樣本對照表，hd5-grill 第三節第九分支）。建議寫在路線那一行：路線：…，高風險：…，外部系統：無，理由：…"
        $routeNote += ' external=unknown'
    } else {
        $external = $extM.Groups[1].Value
        $routeNote += " external=$(if ($external -eq '有') { 'yes' } else { 'no' })"
    }
}

# ── 1. 質詢閘 ───────────────────────────────────────────────────────────
$markerPattern = '已拍板|已查證|已轉單'
$grillNote = ''
if ($Skip) {
    $grillNote = 'grill=skip'
} elseif ($route -eq '小問題' -and $Role -eq 'sa') {
    $grillNote = 'upstream=none（小問題路線不需要 pm/）'
} elseif ($route -eq '小問題') {
    $saDir = Join-Path $resolvedCase 'sa'
    $docs = @(Get-ChildItem -LiteralPath $saDir -Filter 'bug-analysis*.md' -File -ErrorAction SilentlyContinue)
    if ($docs.Count -eq 0) {
        Write-Error "GRILL_GATE=fail role=$Role route=小問題: 缺 $saDir\bug-analysis.md。小問題／緊急 bug 也要先派 sa-expert 盤查，SA 文件寫完才派 PG（sa-expert.md「小問題模式」）"
        exit 10
    }
    $ok = $null; $why = @()
    foreach ($d in $docs) {
        $t = Get-Content -Raw -LiteralPath $d.FullName -Encoding UTF8
        $miss = @('原因', '影響範圍', '同類位置', '修法' | Where-Object { $t -notmatch "(?m)^#{2,3}\s*(\d+[.、]\s*)?$_" })
        $done = ($t -match $markerPattern) -or ($t -match '待決事項\s*[:：]\s*(無|0\s*題)')
        if ($miss.Count -eq 0 -and $done) { $ok = $d; break }
        if ($miss.Count) { $why += "$($d.Name) 缺小節：$($miss -join '、')" }
        if (-not $done) { $why += "$($d.Name) 沒有終止標記（已拍板／已查證／已轉單，或「待決事項：無」）" }
    }
    if ($null -eq $ok) {
        Write-Error ("GRILL_GATE=fail role=$Role route=小問題: SA 分析文件不完整：" + ($why -join '；'))
        exit 10
    }
    $grillNote = "upstream=sa/$($ok.Name)"
    # 逃逸（2026-11-28，只警告）：上線後才發現的缺陷要記回來源案（退回總帳 輪次＝上線），沒寫就看不出哪一關漏掉
    $escM = [regex]::Match((Get-Content -Raw -LiteralPath $ok.FullName -Encoding UTF8), '逃逸\**\s*[:：]\s*\**\s*(是|否)([^\r\n]*)')
    if (-not $escM.Success) {
        $gateWarnings += "逃逸：sa/$($ok.Name) 沒寫「逃逸：是，來源 #NNN（該被哪一關抓到）」或「逃逸：否（理由）」。已上線功能的 bug 要記回原本的案子，退回總帳才看得出哪一關漏掉（sa-expert.md「小問題模式」第 3 條）"
    } elseif ($escM.Groups[1].Value -eq '是' -and $escM.Groups[2].Value -notmatch '#\s*\d+') {
        $gateWarnings += "逃逸：sa/$($ok.Name) 寫了「逃逸：是」但沒寫來源案號，寫成「逃逸：是，來源 #NNN」（結案時 check-rework-ledger.mjs 會要求）"
    } else { $grillNote += " escape=$(if ($escM.Groups[1].Value -eq '是') { 'yes' } else { 'no' })" }
} else {
    $upstream = if ($Role -eq 'sa') { 'pm' } else { 'sa' }
    $upstreamPath = Join-Path $resolvedCase $upstream
    if (-not (Test-Path -LiteralPath $upstreamPath -PathType Container)) {
        Write-Error "GRILL_GATE=fail role=$Role missing-directory=$upstreamPath"
        exit 2
    }
    $records = @(Get-ChildItem -LiteralPath $upstreamPath -Filter 'grill-*.md' -File -ErrorAction SilentlyContinue)
    if ($records.Count -eq 0) {
        Write-Error "GRILL_GATE=fail role=$Role missing=$upstreamPath\grill-*.md"
        exit 3
    }
    $validRecords = @($records | Where-Object { (Get-Content -Raw -LiteralPath $_.FullName -Encoding UTF8) -match $markerPattern })
    if ($validRecords.Count -eq 0) {
        Write-Error "GRILL_GATE=fail role=$Role records-have-no-terminal-marker"
        exit 4
    }
    $grillNote = "upstream=$upstream records=$($validRecords.Count)"
}

# ── 1a. 待拍板閘（派實作／QA 前；2026-11-24）────────────────────────────────
# grill 紀錄「有終止標記」不代表每題都收斂：還有「待拍板」或「[待確認]」而且沒轉單的行就擋（hd5-grill 第六節第 1 條）。
if ($isDownstream -and -not $Skip) {
    $pendingHits = @()
    foreach ($dir in 'pm', 'sa') {
        foreach ($g in @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase $dir) -Filter 'grill-*.md' -File -ErrorAction SilentlyContinue)) {
            $n = 0
            foreach ($line in @(Get-Content -LiteralPath $g.FullName -Encoding UTF8)) {
                $n++
                if (-not (Test-PendingLine $line)) { continue }
                $snip = $line.Trim(); if ($snip.Length -gt 60) { $snip = $snip.Substring(0, 60) + '…' }
                $pendingHits += "$dir/$($g.Name):$n「$snip」"
            }
        }
    }
    if ($pendingHits.Count) {
        Write-Error ("GRILL_GATE=fail role=$Role pending: 質詢紀錄還有 $($pendingHits.Count) 處待拍板／[待確認]（沒標已轉單）：" + (($pendingHits | Select-Object -First 8) -join '；') +
            $(if ($pendingHits.Count -gt 8) { "；…另 $($pendingHits.Count - 8) 處" } else { '' }) +
            "。先一題一題問使用者拍板（或轉單給需求方並標「已轉單」），回填紀錄後再派（hd5-grill 第六節）")
        exit 12
    }
    $grillNote += ' pending=0'
}

# ── 1b'. PM 問卷回收閘（路線＝PM 端已完成；2026-11-24）─────────────────────────
# 需求方的問卷 spec_*_r*.html 要有對應的 *_answer*.html，才算「Open Questions 都有答案」（hd5-workflow「案件路線」）。
if ($route -eq 'PM端已完成') {
    $qDirs = @((Join-Path $resolvedCase 'pm'), (Join-Path $resolvedCase 'case_spec_content\attachments'))
    $questionnaires = @(foreach ($d in $qDirs) { Get-ChildItem -LiteralPath $d -Filter 'spec_*.html' -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.BaseName -match '^spec_.+_r\d+' -and $_.BaseName -notmatch '_answer' } })
    $answers = @(foreach ($d in @((Join-Path $resolvedCase 'pm'), (Join-Path $resolvedCase 'case_spec_content'))) { Get-ChildItem -LiteralPath $d -Filter '*_answer*.html' -File -Recurse -ErrorAction SilentlyContinue })
    $noAnswer = @($questionnaires | Where-Object { $b = $_.BaseName; -not @($answers | Where-Object { $_.Name.StartsWith("$($b)_answer", [StringComparison]::OrdinalIgnoreCase) }).Count } |
        ForEach-Object { $_.Name } | Sort-Object -Unique)
    if ($noAnswer.Count) {
        Write-Error ("GRILL_GATE=fail role=$Role route=PM端已完成 answer: 需求問卷還沒有回收答覆：" + ($noAnswer -join '、') +
            "（要有同名的 <問卷>_answer*.html，放 pm/ 或 case_spec_content/）。沒答的題先問需求方，答覆檔放進來再派（hd5-spec-html）")
        exit 13
    }
    if ($questionnaires.Count) { $grillNote += " answers=$($questionnaires.Count)" }
}

# ── 1c. 外部系統樣本閘（外部系統：有，派實作／QA 前；2026-11-25）────────────────────
# #2164 R1：開發只用一個真實電號測，另外兩種電號型態到驗收才炸。sa/external-samples.md 的樣本對照表至少一列，
# 每列「真實樣本」要有值，或寫「待提供（誰）」（測試資料由需求方準備，開發不造）。
if ($external -eq '有' -and $isDownstream) {
    Assert-VerifyLib '外部系統樣本閘'
    $smpPath = Join-Path $resolvedCase 'sa\external-samples.md'
    $why = ''
    if (-not (Test-Path -LiteralPath $smpPath)) { $why = '缺 sa/external-samples.md' }
    else {
        $smp = Get-ExternalSamples -Path $smpPath
        if (-not $smp.Found) { $why = 'sa/external-samples.md 沒有樣本對照表（表頭要有「變化」與「真實樣本」欄）' }
        elseif (@($smp.Rows).Count -eq 0) { $why = 'sa/external-samples.md 的樣本對照表一列都沒有' }
        else {
            $bad = @($smp.Rows | Where-Object { $_.Problem } | ForEach-Object { "「$($_.Name)」$($_.Problem)" })
            if ($bad.Count) { $why = 'sa/external-samples.md 樣本不齊：' + ($bad -join '；') }
        }
    }
    if ($why) {
        $gateWarnings += "外部系統樣本：$why。SA 要列出對方會有幾種變化（類型、版型、期間、欄位有無、錯誤頁），每種寫真實樣本，沒有的寫「待提供（誰）」並轉題給需求方（hd5-grill 第三節第九分支）"
    } else {
        $grillNote += " samples=$(@($smp.Rows).Count)"
    }
}

# ── 1d. 驗收回合閘（qa/rework-log.md 有「新規則」退回，派實作／QA 前；-Skip 時一起跳過；2026-11-25）───────
# #2164 R3、R4：需求方在退回裡給了新規則，開發照自己的理解做、邊界寫在送驗留言 ⇒ 又退一輪。
# 每個處理類別＝新規則的輪次 R{k}，pm/ 或 sa/ 的 grill-*.md 要有標題含「驗收回合」與 R{k} 的小節，
# 小節內至少一個已拍板／已查證／已轉單，而且沒有待拍板行（判定同 exit 12）。
if ($isDownstream -and -not $Skip) {
    $rwPath = Join-Path $resolvedCase 'qa\rework-log.md'
    if (Test-Path -LiteralPath $rwPath) {
        Assert-VerifyLib '驗收回合閘'
        $rw = Get-ReworkLog -Path $rwPath
        $ruleRounds = @($rw.Rows | Where-Object { $_.Category -match '新規則' } | ForEach-Object { $_.Round } | Sort-Object -Unique)
        if ($ruleRounds.Count) {
            $okRounds = @{}; $badSec = @()
            foreach ($dir in 'pm', 'sa') {
                foreach ($g in @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase $dir) -Filter 'grill-*.md' -File -ErrorAction SilentlyContinue)) {
                    $gl = @(Get-Content -LiteralPath $g.FullName -Encoding UTF8)
                    for ($i = 0; $i -lt $gl.Count; $i++) {
                        $hm = [regex]::Match($gl[$i], '^(#{1,6})\s+.*驗收回合')
                        if (-not $hm.Success) { continue }
                        $lvl = $hm.Groups[1].Value.Length
                        $rounds = @([regex]::Matches($gl[$i], 'R\s*(\d+)') | ForEach-Object { [int]$_.Groups[1].Value })
                        $body = @()
                        for ($j = $i + 1; $j -lt $gl.Count; $j++) {
                            $h2 = [regex]::Match($gl[$j], '^(#{1,6})\s'); if ($h2.Success -and $h2.Groups[1].Value.Length -le $lvl) { break }
                            $body += $gl[$j]
                        }
                        $hasMarker = (($body -join "`n") -match $markerPattern)
                        $pend = @($body | Where-Object { Test-PendingLine $_ })
                        if ($hasMarker -and $pend.Count -eq 0) { foreach ($k in $rounds) { $okRounds[$k] = "$dir/$($g.Name)" } }
                        else { $badSec += "$dir/$($g.Name):$($i + 1)（$(if (-not $hasMarker) { '沒有已拍板／已查證／已轉單' } else { "還有 $($pend.Count) 題待拍板" })）" }
                    }
                }
            }
            $missRounds = @($ruleRounds | Where-Object { -not $okRounds.ContainsKey($_) })
            if ($missRounds.Count) {
                $gateWarnings += ("驗收回合：qa/rework-log.md 的 " + (($missRounds | ForEach-Object { "R$_" }) -join '、') + " 退回是「新規則」，" +
                    "但 pm/ 或 sa/ 的 grill-*.md 沒有收斂完的「驗收回合 R{k}」小節" + $(if ($badSec.Count) { "（不合格的小節：$($badSec -join '；')）" } else { '' }) +
                    "。先查判斷依據的欄位何時被寫入、用選擇題請需求方逐項勾，答案寫進「## 驗收回合 R{k}」小節再派實作（hd5-grill 第二節第 6 條）")
            }
            $grillNote += " rework-rules=$(($ruleRounds | ForEach-Object { "R$_" }) -join ',')"
        }
    }
}

# ── 1g. 同一根因連兩輪退回 ⇒ 先驗前提（派實作／QA 前；-Skip 時一起跳過；2026-11-28，只警告）───────
# 同一案的 qa/rework-log.md 裡，同一個根因類別（新需求除外）出現在兩輪以上 ⇒ 兩次修法很可能建立在同一個錯的前提上。
# 派下一次修之前，rework-log 要有一行「前提檢查 R{k}：…」（k＝最近那一輪）：寫出共同的前提、怎麼直接驗的、結果（hd5-workflow「驗收退回之後」）。
if ($isDownstream -and -not $Skip) {
    $rwPath2 = Join-Path $resolvedCase 'qa\rework-log.md'
    if (Test-Path -LiteralPath $rwPath2) {
        Assert-VerifyLib '前提檢查'
        $rw2 = Get-ReworkLog -Path $rwPath2
        $rwText = Get-Content -Raw -LiteralPath $rwPath2 -Encoding UTF8
        $repeat = @($rw2.Rows | Where-Object { $_.RootCause -and $_.RootCause -ne '新需求' } | Group-Object RootCause |
            Where-Object { @($_.Group | ForEach-Object { $_.Round } | Sort-Object -Unique).Count -ge 2 })
        foreach ($g in $repeat) {
            $rounds = @($g.Group | ForEach-Object { $_.Round } | Sort-Object -Unique)
            $latestR = $rounds[-1]
            if ($rwText -notmatch "(?m)前提檢查\s*R\s*$latestR(?!\d)[^\r\n]*[:：]\s*\S") {
                $gateWarnings += ("前提檢查：qa/rework-log.md 的根因「$($g.Name)」在 $(($rounds | ForEach-Object { "R$_" }) -join '、') 都出現——" +
                    "派下一次修之前，先把這幾次修法共同依賴的前提寫成一行「前提檢查 R$($latestR)：前提是…；怎麼直接驗的…；結果…」並真的驗過（hd5-workflow「驗收退回之後」）")
            }
        }
        if ($repeat.Count) { $grillNote += " repeat-cause=$(($repeat | ForEach-Object { $_.Name }) -join ',')" }
    }
}

# ── 1e. 設計形狀（四角色／PM 端已完成，派實作／QA 前；-Skip 時一起跳過；2026-11-28）───────
# SA 設計質詢的第十分支（hd5-grill 第三節第 1 條）：sa/grill-*.md 要有標題含「設計形狀」的小節，
# 小節內至少一個已拍板／已查證／已轉單或「N/A」。只警告不擋：寫得好不好是內容判斷，擋了只會換來一個空殼小節。
if ($isDownstream -and -not $Skip -and $route -in @('四角色', 'PM端已完成')) {
    $shapeOk = $false; $shapeBad = @()
    foreach ($g in @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'sa') -Filter 'grill-*.md' -File -ErrorAction SilentlyContinue)) {
        $gl = @(Get-Content -LiteralPath $g.FullName -Encoding UTF8)
        for ($i = 0; $i -lt $gl.Count; $i++) {
            $hm = [regex]::Match($gl[$i], '^(#{1,6})\s+.*設計形狀')
            if (-not $hm.Success) { continue }
            $lvl = $hm.Groups[1].Value.Length; $body = @()
            for ($j = $i + 1; $j -lt $gl.Count; $j++) {
                $h2 = [regex]::Match($gl[$j], '^(#{1,6})\s'); if ($h2.Success -and $h2.Groups[1].Value.Length -le $lvl) { break }
                $body += $gl[$j]
            }
            if ((($body -join "`n") -match $markerPattern) -or (($body -join "`n") -cmatch 'N/A')) { $shapeOk = $true } else { $shapeBad += "sa/$($g.Name):$($i + 1)" }
        }
    }
    if ($shapeOk) { $grillNote += ' design-shape=ok' }
    else {
        $gateWarnings += ("設計形狀：sa/grill-*.md 沒有收斂的「設計形狀」小節" + $(if ($shapeBad.Count) { "（小節裡沒有已拍板／已查證／已轉單或 N/A：$($shapeBad -join '、')）" } else { '' }) +
            "。SA 設計質詢要回答第十分支：資料形狀、領域規則放哪、邊界、冪等、共用狀態、重新設計還是硬接、2～3 個備選方案；無關的項寫「N/A－理由」（hd5-grill 第三節第 1 條）")
    }
}

# ── 1h. 雛形畫面（派實作／QA 前；-Skip 時一起跳過；2026-12-10）─────────────────────
# 依據：ISRM #1122 工單寫明「畫面依雛型 v72」，SA 設計與 20 份派工單都沒引用，做出來的頁籤／選單／儀表板跟雛形不同，手測退兩次；
# 舊規則只在站上關卡比雛形、SA 只在「PM 附件含雛形」時驗樣式名稱。只警告不擋：雛形畫得對不對、差異要不要做是需求判斷。
# 需求有雛形＝spec_*.md 提到雛形／雛型／示意圖／理想圖／mockup／prototype，或 case_spec_content/（不含 related/ 引用工單）、pm/ 有這類檔名；
# spec 寫「雛形：無」（雛型／示意圖同）視為沒有。有雛形 ⇒ sa/prototype-screens.md 要有表頭含「雛形出處」「分類」的表、至少一列、
# 每列分類是 本單做／別單做／拍板不做（待需求方決定＝還沒定，照樣警告）。
if ($isDownstream -and -not $Skip) {
    $protoWord = '雛形|雛型|示意圖|理想圖|(?i:mock-?up|prototype)'
    $protoNone = '(?m)^\s*(?:[-*]\s*)?(?:雛形|雛型|示意圖)\s*[:：]\s*(?:無|沒有|N/?A)'
    $protoWhy = @(); $declaredNone = $false
    foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'case_spec_content') -Filter 'spec_*.md' -File -ErrorAction SilentlyContinue)) {
        $st = Get-Content -Raw -LiteralPath $f.FullName -Encoding UTF8
        if ($st -match $protoNone) { $declaredNone = $true; continue }
        if ($st -match $protoWord) { $protoWhy += "case_spec_content/$($f.Name) 提到「$($Matches[0])」" }
    }
    foreach ($d in @('case_spec_content', 'pm')) {
        $root = Join-Path $resolvedCase $d
        if (-not (Test-Path -LiteralPath $root)) { continue }
        foreach ($pf in @(Get-ChildItem -LiteralPath $root -File -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.FullName.Substring($root.Length) -notmatch '^[\\/]related[\\/]' -and $_.Name -match "$protoWord|理想_|(?i:^proto_)" })) {
            $protoWhy += "$d$($pf.FullName.Substring($root.Length) -replace '\\', '/')"
        }
    }
    if ($declaredNone) { $grillNote += ' prototype=none' }
    elseif ($protoWhy.Count) {
        $psPath = Join-Path $resolvedCase 'sa\prototype-screens.md'
        $psWhy = ''
        if (-not (Test-Path -LiteralPath $psPath)) { $psWhy = '缺 sa/prototype-screens.md' }
        else {
            $rows = @(); $catIdx = -1; $inTable = $false
            foreach ($line in @(Get-Content -LiteralPath $psPath -Encoding UTF8)) {
                if (-not $line.TrimStart().StartsWith('|')) { $inTable = $false; continue }
                $cells = @($line.Trim().Trim('|') -split '\|' | ForEach-Object { $_.Trim() })
                if (-not $inTable) {
                    if ($line -match '雛形出處' -and $line -match '分類') { $inTable = $true; $catIdx = [Array]::IndexOf($cells, ($cells | Where-Object { $_ -match '分類' } | Select-Object -First 1)) }
                    continue
                }
                if ($cells[0] -match '^:?-{2,}') { continue }
                $rows += , @($cells[0], $(if ($catIdx -ge 0 -and $catIdx -lt $cells.Count) { $cells[$catIdx] } else { '' }))
            }
            if ($catIdx -lt 0) { $psWhy = 'sa/prototype-screens.md 沒有表頭含「雛形出處」「分類」的表' }
            elseif (-not $rows.Count) { $psWhy = 'sa/prototype-screens.md 的畫面表一列都沒有' }
            else {
                $badCat = @($rows | Where-Object { ($_[1] -replace '[\*`_]', '').Trim() -notmatch '^(本單做|別單做|拍板不做)' })
                if ($badCat.Count) { $psWhy = "sa/prototype-screens.md 有 $($badCat.Count) 列分類還沒定（只認 本單做／別單做／拍板不做；待需求方決定的要列成待拍板題問到有答案）：$((@($badCat | Select-Object -First 5 | ForEach-Object { "$($_[0])＝$(if ($_[1]) { $_[1] } else { '空白' })" })) -join '、')" }
            }
        }
        if ($psWhy) {
            $gateWarnings += ("雛形畫面：需求有雛形（$((@($protoWhy | Select-Object -First 3)) -join '；')$(if ($protoWhy.Count -gt 3) { '…' })），但$psWhy。" +
                "SA 要先列每個畫面對應雛形哪一頁、分類、與規格的差異，派工單每個畫面寫「照雛形 {出處}」（hd5-workflow「需求有雛形時」）；確定沒有雛形就在 spec_001.md 寫「雛形：無」")
        } else { $grillNote += ' prototype-screens=ok' }
    }
}

# ── 1b. 對抗輪閘（高風險：是，派 PG／QA 前；2026-11-23）────────────────────────
# 依據：#884 的 SA 寫錯 SQL，到執行時才撞到。高風險案 SA 產出後另派全新子代理（不可 fork）專門推翻 SA 結論，
# 結果寫 sa/adversarial-review*.md，要有「對抗結論：」一行，且每條問題都處理完（已拍板／已查證／已轉單／已修正，或寫「無問題」）。
$riskNote = ''
if ($risk -eq '是' -and $isDownstream) {
    # 2026-12-05（#2333 實例）：原本任一份有「對抗結論：」＋任一處理字眼就放行，結論寫「不通過」、或只剩舊輪檔也會過。
    # 改成只看最新一輪（adversarial-review.md＝第 0 輪 < _R1 < _R1b < _R2，數字比大小；同輪看修改時間），
    # 且檔內最後一個「對抗結論：」不可含「不通過」。
    $adv = @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'sa') -Filter 'adversarial-review*.md' -File -ErrorAction SilentlyContinue |
        Sort-Object @{ Expression = { if ($_.BaseName -match '_R(\d+)([a-z]?)$') { [int]$Matches[1] } else { 0 } } },
                    @{ Expression = { if ($_.BaseName -match '_R(\d+)([a-z]?)$') { $Matches[2] } else { '' } } },
                    @{ Expression = { $_.LastWriteTimeUtc } })
    $okAdv = $null; $advWhy = ''
    if ($adv.Count) {
        $latestAdv = $adv[-1]
        $t = Get-Content -Raw -LiteralPath $latestAdv.FullName -Encoding UTF8
        $concl = @([regex]::Matches($t, '(?m)^.*對抗結論\s*[:：](.*)$'))
        if (-not $concl.Count) { $advWhy = "$($latestAdv.Name)（最新一輪）沒有「對抗結論：」" }
        # 2026-12-05 R1-02（#2333 獨立驗收 R1b、R2）：黑名單擋不完（「未能通過」「不予通過」「有條件通過」都含「通過」）。
        # 改白名單（使用者 12-05 拍板）：結論值去掉 Markdown 標記後，必須以「通過」或「無問題」開頭，後面只能接結束或附註（括號、標點、空白）。
        # 舊的自由格式（有條件通過／需修正後可用／部分推翻…）一律擋：條件處理完後補一行「對抗結論：通過（…）」。
        elseif (($concl[-1].Groups[1].Value -replace '[\*`_]', '').Trim() -notmatch '^(通過|無問題)($|[\s（(，,；;。:：])') { $advWhy = "$($latestAdv.Name)（最新一輪）對抗結論是「$($concl[-1].Groups[1].Value.Trim())」——不是「通過」或「無問題」開頭。未通過：SA 修正後再派全新子代理跑下一輪（adversarial-review_R{n+1}.md）；舊格式（有條件通過、需修正後可用…）：確認條件都處理完後，在檔尾補一行「對抗結論：通過（條件已處理：…）」" }
        elseif ($t -notmatch '已拍板|已查證|已轉單|已修正|無問題|通過') { $advWhy = "$($latestAdv.Name)（最新一輪）問題還沒處理完（已拍板／已查證／已轉單／已修正／無問題）" }
        else { $okAdv = $latestAdv }
    }
    if (-not $okAdv) {
        $why = if ($adv.Count) { $advWhy } else { "缺 sa/adversarial-review.md" }
        Write-Error "GRILL_GATE=fail role=$Role risk=high: $why。高風險案在 SA 之後、派 PG 前要派全新子代理（不可 fork）挑 SA 的錯（AGENTS.md「案件路線」）"
        exit 11
    }
    $riskNote = " adversarial=sa/$($okAdv.Name)"
}

# ── 2. 功能地圖閘（PG／QA 開工前；-Skip 不跳過這一段）───────────────────────
$featureNote = ''
if ($isDownstream -and -not $closing) {
    if (-not [string]::IsNullOrWhiteSpace($SkipFeatureMap)) {
        $featureNote = " feature-map=skip reason=$SkipFeatureMap"
    } else {
        $sources = @()
        $sources += @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'sa') -Include '*.feature', '*.md' -File -Recurse -ErrorAction SilentlyContinue)
        $sources += @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'case_spec_content') -Filter 'spec_*.md' -File -ErrorAction SilentlyContinue)
        $sources += @(Get-ChildItem -LiteralPath (Join-Path $resolvedCase 'pg') -Filter '*.md' -File -ErrorAction SilentlyContinue)
        $ids = @()
        foreach ($f in $sources) {
            foreach ($m in [regex]::Matches((Get-Content -Raw -LiteralPath $f.FullName -Encoding UTF8), '@功能[:：]([A-Za-z0-9][A-Za-z0-9._-]*)')) { $ids += $m.Groups[1].Value }
        }
        $ids = @($ids | Sort-Object -Unique)
        # 功能編號＝功能檔名，地圖檢查只收小寫英數＋連字號；這裡收得寬是為了把寫錯的指出來，不要靜默當成沒標
        $badIds = @($ids | Where-Object { $_ -cnotmatch '^[a-z0-9][a-z0-9-]*$' })
        if ($badIds.Count -gt 0) {
            Write-Error ("GRILL_GATE=fail role=$Role feature-map: 功能編號格式不對（只能小寫英數與連字號，要跟 verify/features/ 的檔名一樣）：" + ($badIds -join '、'))
            exit 7
        }
        if ($ids.Count -eq 0) {
            Write-Error ("GRILL_GATE=fail role=$Role feature-map: 本案沒有標任何 @功能:<編號>。四角色由 SA 標在 sa/*.feature；小問題由 SA 標在 sa/bug-analysis.md；" +
                "也可由主對話標在 case_spec_content/spec_001.md 的驗收條件旁；功能編號＝AI_Service/verify/features/ 的檔名，" +
                "地圖沒有就先建骨架（hd5-verify skill）。純工具、無使用者功能才用 -SkipFeatureMap ""理由""")
            exit 5
        }
        if ([string]::IsNullOrWhiteSpace($VerifyRoot)) { $VerifyRoot = Join-Path (Split-Path (Split-Path $resolvedCase -Parent) -Parent) 'verify' }
        if (-not (Get-Command Test-VerifyMap -ErrorAction SilentlyContinue)) { . $vlib }
        $map = Test-VerifyMap -VerifyRoot $VerifyRoot
        if (-not $map.Passed) {
            Write-Error ("GRILL_GATE=fail role=$Role feature-map: 功能地圖不合格（$VerifyRoot）：" + ($map.Reasons -join '；'))
            exit 6
        }
        $missing = @($ids | Where-Object { $map.FeatureIds -notcontains $_ })
        if ($missing.Count) {
            Write-Error ("GRILL_GATE=fail role=$Role feature-map: 本案標的功能不在地圖：" + (($missing | ForEach-Object { "verify/features/$_.md" }) -join '、') + "（先建骨架檔，格式見 hd5-verify skill）")
            exit 7
        }
        $featureNote = " features=$($ids -join ',')"
    }
}

# 警告處理表（2026-11-29）：<案子>/gate-warnings.md 的表格 | 警告 | 處理 | 理由 |，處理＝不適用／使用者同意略過（日期），理由不可空。
# 記了的警告派代理時不再逐項印（一行帶過），結案時不擋；沒記的派代理照樣只警告，結案（-Role close）擋 exit 17。
$kindOf = { param($w) ($w -split '：', 2)[0] }
$handled = @{}; $badRows = @()
$gwPath = Join-Path $resolvedCase 'gate-warnings.md'
if (Test-Path -LiteralPath $gwPath) {
    foreach ($line in @(Get-Content -LiteralPath $gwPath -Encoding UTF8)) {
        if (-not $line.TrimStart().StartsWith('|')) { continue }
        $cells = @($line.Trim().Trim('|') -split '\|' | ForEach-Object { $_.Trim() })
        if ($cells.Count -lt 3 -or $cells[0] -eq '警告' -or $cells[0] -match '^:?-{2,}') { continue }
        if ($cells[1] -match '^(不適用|使用者同意略過)' -and $cells[2]) { $handled[$cells[0]] = "$($cells[1])：$($cells[2])" }
        else { $badRows += "「$($cells[0])」" + $(if ($cells[1] -notmatch '^(不適用|使用者同意略過)') { '處理欄要寫「不適用」或「使用者同意略過（日期）」' } else { '理由是空的' }) }
    }
}
$open = @($gateWarnings | Where-Object { -not $handled.ContainsKey((& $kindOf $_)) })
$done = @($gateWarnings | Where-Object { $handled.ContainsKey((& $kindOf $_)) })
$doneKinds = @($done | ForEach-Object { & $kindOf $_ } | Select-Object -Unique)
$howTo = "修掉，或確定不適用就在 <案子>/gate-warnings.md 記一列 | 警告類別 | 不適用｜使用者同意略過（日期） | 理由 |"
$roleOut = if ($closing) { 'close' } else { $Role }

if ($closing) {
    if ($open.Count) {
        $kinds = @($open | ForEach-Object { & $kindOf $_ } | Select-Object -Unique)
        foreach ($w in $open) { Write-Output "grill-gate 警告（結案前還沒處理）：$w" }
        if ($badRows.Count) { Write-Output "grill-gate 處理表不算數：$($badRows -join '；')" }
        Write-Error ("GRILL_GATE=fail role=close warnings: 還有 $($open.Count) 項警告還沒處理（$($kinds -join '、')）。$howTo" +
            $(if ($badRows.Count) { "。gate-warnings.md 有列不算數：$($badRows -join '；')" } else { '' }))
        exit 17
    }
    $note = if ($doneKinds.Count) { " warnings-handled=$($doneKinds -join ',')" } else { '' }
    Write-Output "GRILL_GATE=pass role=close $routeNote $grillNote$riskNote$note"
    exit 0
}

# 警告摘要（2026-11-28）：警告種類變多，放行訊息一長就容易被略過 ⇒ 先一行摘要（幾項、哪幾類），再逐項編號
if ($open.Count) {
    $kinds = @($open | ForEach-Object { & $kindOf $_ } | Select-Object -Unique)
    Write-Output "grill-gate 警告摘要：共 $($open.Count) 項（$($kinds -join '、')）——現在不擋，但結案前沒處理會擋（工單閘／-Role close）。$howTo"
    $i = 0
    foreach ($w in $open) { $i++; Write-Output "grill-gate 警告：[$i/$($open.Count)] $w" }
}
if ($doneKinds.Count) { Write-Output "grill-gate 已記處理：$($done.Count) 項（$($doneKinds -join '、')；gate-warnings.md）" }
if ($badRows.Count) { Write-Output "grill-gate 警告：gate-warnings.md 有列不算數：$($badRows -join '；')" }
Write-Output "GRILL_GATE=pass role=$roleOut $routeNote $grillNote$riskNote$featureNote"
exit 0
