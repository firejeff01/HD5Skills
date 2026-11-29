<#
.SYNOPSIS
  代理檔（.claude/agents/*.md）的三方比對合併：以「## 小節」為單位比「基準（上次同步的範本）／新範本／專案現在的檔」。
  install.ps1 -Update 用；純函式，不讀寫檔（測試：tests/agent-merge.tests.ps1）。

  每一節的判定（Norm 後比較：行尾空白、CRLF、節尾空行不算差異）：
    專案＝範本                     ⇒ 不動
    專案沒這節、基準也沒有這節     ⇒ 範本新加的 ⇒ 插入（接在範本裡前一節的後面）
    專案沒這節、根本沒有基準       ⇒ 衝突、不插入，只點名有把握的同義節；結果另帶 ProjectOnly（專案獨有的節），報告列給合併的人逐一對照（2026-11-28 IMOCore、11-29 king_wu 實測）
    專案沒這節、基準有             ⇒ 專案刪掉的 ⇒ 範本沒改就不管；範本改了列衝突
    專案＝基準、範本改了           ⇒ 換成範本
    專案改過、範本＝基準           ⇒ 保留專案的
    專案、範本都跟基準不同         ⇒ 衝突（不動專案，列報告）
    沒有基準（第一次）、內容不同   ⇒ 衝突
    基準有、範本已刪的節           ⇒ 專案沒改過就移除；改過就保留並列備註
  不動的節：受保護的節（「本專案技術架構重點」）；沒有基準時的前言（frontmatter＋第一個 ## 之前的文字，專案常改名、改描述）。
  新基準：每節沒衝突就記範本版本；有衝突就留舊基準（沒有就不記），下次照樣列衝突，直到 -AcceptAgents。
  沒有基準又有衝突：整份不建基準（BaseText＝$null），等 -AcceptAgents 才建——否則下次會把這次沒插入的節當成範本新加的插進去。
#>

$script:AgentProtectedHeadings = @('本專案技術架構重點')

function Get-AgentNorm([string]$s) {
    if ($null -eq $s) { return $null }
    return ((($s.Replace("`r`n", "`n")) -split "`n" | ForEach-Object { $_.TrimEnd() }) -join "`n").Trim("`n")
}

# 切成 [{ Key; Heading; Text }]：Key '' 是前言；同名的節第二個起 Key 加「#2」；程式碼區塊裡的「## 」不算標題
function Split-AgentSections([string]$text) {
    $lines = $text.Replace("`r`n", "`n") -split "`n"
    $list = [Collections.Generic.List[object]]::new()
    $seen = @{}
    $curKey = ''; $curHead = ''; $buf = [Collections.Generic.List[string]]::new(); $fence = $null
    foreach ($l in $lines) {
        if ($l -match '^\s*(`{3,}|~{3,})') {
            $m = $Matches[1]
            if (-not $fence) { $fence = $m } elseif ($m[0] -eq $fence[0] -and $m.Length -ge $fence.Length) { $fence = $null }
        } elseif (-not $fence -and $l -match '^##\s+(.+?)\s*$') {
            $list.Add([pscustomobject]@{ Key = $curKey; Heading = $curHead; Text = ($buf -join "`n").TrimEnd() })
            $h = $Matches[1]; $seen[$h] = 1 + [int]$seen[$h]
            $curKey = if ($seen[$h] -gt 1) { "$h#$($seen[$h])" } else { $h }; $curHead = $h
            $buf = [Collections.Generic.List[string]]::new()
        }
        $buf.Add($l)
    }
    $list.Add([pscustomobject]@{ Key = $curKey; Heading = $curHead; Text = ($buf -join "`n").TrimEnd() })
    return , $list
}

# 標題相近（可能是同義節）——只點有把握的，寧缺勿錯（2026-11-29 king_wu 實測：只看共用的字，「測試」「格式」這種常見詞會誤點、用字不同的同義節又漏）：
#   1. 兩邊都寫「階段 N」且 N 相同（「六階段」＝共六個階段，不算）
#   2. 一邊的核心字（去掉括號補充、標點、數字）整段出現在另一邊（報告 ⊂ 紀錄與報告）；短的（2～4 字）依序出現在不長於兩倍的另一邊也算（新原則 ⊂ 新的原則）
#   3. 共用的相鄰兩字 ≥ 2 組，且佔較短那邊的 1/3 以上（技術版 Gherkin 格式 ↔ 工程師版 Gherkin；假訊號 ↔ 第五原則：假訊號）
#   最多回傳 2 個，最像的在前。認不出的（標題用字完全不同）交給合併的人對照「專案獨有的節」清單。
function Get-AgentStage([string]$s) {
    $m = [regex]::Match($s, '階段\s*([一二三四五六七八九十]+|\d+)')
    if (-not $m.Success) { return $null }
    $v = $m.Groups[1].Value; $n = '一二三四五六七八九十'.IndexOf($v)
    if ($v -match '^\d+$') { return [int]$v } elseif ($v.Length -eq 1 -and $n -ge 0) { return $n + 1 } else { return $v }
}
function Get-AgentSimilarHeadings([string]$Heading, [string[]]$Candidates) {
    $core = { param($s) (($s -replace '[（(][^）)]*[）)]', '') -replace '[\s\p{P}\p{S}\d]', '').ToLowerInvariant() }
    $grams = { param($s) $h = @{}; for ($i = 0; $i -lt $s.Length - 1; $i++) { $h[$s.Substring($i, 2)] = 1 }; $h }
    $inOrder = { param($short, $long) $j = 0; foreach ($ch in $long.ToCharArray()) { if ($j -lt $short.Length -and $ch -eq $short[$j]) { $j++ } }; $j -eq $short.Length }
    $a = & $core $Heading; $aSt = Get-AgentStage $Heading; $aG = & $grams $a
    $scored = foreach ($c in @($Candidates)) {
        $b = & $core $c; $bSt = Get-AgentStage $c
        $score = 0
        if ($null -ne $aSt -and $null -ne $bSt -and $aSt -eq $bSt) { $score = 3 }
        elseif ($a.Length -ge 2 -and $b.Length -ge 2) {
            $s, $l = if ($a.Length -le $b.Length) { $a, $b } else { $b, $a }
            if ($l.Contains($s)) { $score = 2 }
            elseif ($s.Length -le 4 -and $l.Length -le 2 * $s.Length -and (& $inOrder $s $l)) { $score = 2 }
            else {
                $bG = & $grams $b; $shared = @($aG.Keys | Where-Object { $bG.ContainsKey($_) }).Count
                $ratio = $shared / [Math]::Max(1, [Math]::Min($aG.Count, $bG.Count))
                if ($shared -ge 2 -and $ratio -ge 0.33) { $score = 1 + $ratio }
            }
        }
        if ($score) { [pscustomobject]@{ Heading = $c; Score = $score } }
    }
    return @($scored | Sort-Object Score -Descending | Select-Object -First 2 | ForEach-Object { $_.Heading })
}

function Join-AgentSections($sections) {
    return ((@($sections | Where-Object { $_.Text }) | ForEach-Object { $_.Text }) -join "`n`n") + "`n"
}

function Merge-AgentSections {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Project,
        [Parameter(Mandatory)][string]$Template,
        [AllowNull()][string]$Base,
        [switch]$Accept   # 使用者已人工合併完：專案不動，基準整份設成範本
    )
    $secP = Split-AgentSections $Project; $secT = Split-AgentSections $Template
    $hasBase = -not [string]::IsNullOrEmpty($Base)
    $secB = if ($hasBase) { Split-AgentSections $Base } else { $null }
    $map = { param($l) $h = @{}; foreach ($s in $l) { $h[$s.Key] = $s }; $h }
    $Pm = & $map $secP; $Tm = & $map $secT; $Bm = if ($hasBase) { & $map $secB } else { @{} }
    $res = [pscustomobject]@{ Text = $Project; BaseText = $null; Changed = $false; Updated = @(); Added = @(); Removed = @(); Conflicts = @(); Notes = @(); ProjectOnly = @() }
    if ($Accept) { $res.BaseText = Join-AgentSections $secT; return $res }

    $out = [Collections.Generic.List[object]]::new(); foreach ($s in $secP) { $out.Add($s) }
    # 專案獨有的節（範本沒有這個標題）：沒有基準時拿來找「標題不同的同義節」
    $projOnly = @($secP | Where-Object { $_.Key -ne '' -and -not $Tm.ContainsKey($_.Key) -and $script:AgentProtectedHeadings -notcontains $_.Heading } | ForEach-Object { $_.Heading })
    $res.ProjectOnly = $projOnly
    $newBase = [Collections.Generic.List[object]]::new()
    $idx = { param($k) for ($i = 0; $i -lt $out.Count; $i++) { if ($out[$i].Key -ceq $k) { return $i } }; return -1 }
    $label = { param($k) if ($k -eq '') { '（前言）' } else { "## $k" } }
    $conflict = { param($k, $why, $b, $p, $t) $res.Conflicts += [pscustomobject]@{ Key = $k; Label = (& $label $k); Reason = $why; Base = $b; Project = $p; Template = $t } }

    for ($ti = 0; $ti -lt $secT.Count; $ti++) {
        $t = $secT[$ti]; $k = $t.Key
        $p = $Pm[$k]; $b = $Bm[$k]
        if ($k -eq '' -and -not $hasBase) { $newBase.Add($t); continue }
        if ($script:AgentProtectedHeadings -contains $t.Heading) { $newBase.Add($t); continue }
        $nt = Get-AgentNorm $t.Text; $np = if ($p) { Get-AgentNorm $p.Text } else { $null }; $nb = if ($b) { Get-AgentNorm $b.Text } else { $null }
        if (-not $p) {
            if ($b) {
                if ($nt -ceq $nb) { $newBase.Add($t) }
                else { & $conflict $k '專案刪掉了這一節，範本後來又改了' $b.Text '' $t.Text; $newBase.Add($b) }
                continue
            }
            if (-not $hasBase -and $k -ne '') {
                # 沒有基準：分不出「範本新加的」還是「專案用別的標題寫了同一件事」⇒ 不插入，列衝突並點名標題相近的節（2026-11-28 IMOCore 實測）
                $like = @(Get-AgentSimilarHeadings -Heading $t.Heading -Candidates $projOnly)
                $why = '沒有基準可比（這個專案第一次做三方比對）：專案沒有這一節（範本有）' +
                    $(if ($like.Count) { "；專案裡標題相近的節：$(($like | ForEach-Object { "## $_" }) -join '、')（可能是同義節，合併時二選一，不要兩節並存）" }
                      else { '；工具比對不出同義節（標題用字不同時認不出）：合併前把本代理的「專案獨有的節」逐一對照，寫同一件事的就二選一，不要兩節並存' })
                & $conflict $k $why '' '' $t.Text
                continue
            }
            if ($k -eq '') { $out.Insert(0, $t) }
            else {
                $at = -1
                for ($j = $ti - 1; $j -ge 0 -and $at -lt 0; $j--) { $at = & $idx $secT[$j].Key }
                if ($at -lt 0) { $at = if ($out.Count -and $out[0].Key -eq '') { 0 } else { -1 } }
                $out.Insert($at + 1, $t)
            }
            $res.Added += (& $label $k); $newBase.Add($t); continue
        }
        if ($np -ceq $nt) { $newBase.Add($t); continue }
        if ($b) {
            if ($np -ceq $nb) { $out[(& $idx $k)] = $t; $res.Updated += (& $label $k); $newBase.Add($t) }
            elseif ($nt -ceq $nb) { $newBase.Add($t) }   # 專案自己改過、範本沒變 ⇒ 保留
            else { & $conflict $k '專案與範本都改過這一節' $b.Text $p.Text $t.Text; $newBase.Add($b) }
        } else {
            $why = if ($hasBase) { '範本新加的一節，專案已有同名的節但內容不同' } else { '沒有基準可比（這個專案第一次做三方比對），內容與範本不同' }
            & $conflict $k $why '' $p.Text $t.Text
        }
    }
    if ($hasBase) {
        foreach ($b in $secB) {
            if ($Tm.ContainsKey($b.Key) -or $b.Key -eq '' -or $script:AgentProtectedHeadings -contains $b.Heading) { continue }
            $p = $Pm[$b.Key]; if (-not $p) { continue }
            if ((Get-AgentNorm $p.Text) -ceq (Get-AgentNorm $b.Text)) { $out.RemoveAt((& $idx $b.Key)); $res.Removed += (& $label $b.Key) }
            else { $res.Notes += "$(& $label $b.Key)：範本已刪除這一節，專案改過，保留" }
        }
    }
    $res.Changed = ($res.Updated.Count + $res.Added.Count + $res.Removed.Count) -gt 0
    if ($res.Changed) { $res.Text = Join-AgentSections $out }
    # 沒有基準又有衝突 ⇒ 不建基準（$null＝呼叫端不要寫），等 -AcceptAgents 才建；
    # 否則下次會把這次沒插入的節（基準也沒有）當成範本新加的再插進去
    $res.BaseText = if (-not $hasBase -and $res.Conflicts.Count) { $null } else { Join-AgentSections $newBase }
    return $res
}
