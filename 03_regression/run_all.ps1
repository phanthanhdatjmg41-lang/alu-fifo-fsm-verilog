param(
    [int]$Seed = 0,      # 0 = chon seed ngau nhien
    [switch]$Mutate      # chay them loi cai co y, moi loi phai bi bat
)

$ms = 'C:\intelFPGA_lite\18.1\modelsim_ase\win32aloem'
$env:Path = "$ms;$env:Path"
Set-Location $PSScriptRoot

if ($Seed -eq 0) { $Seed = Get-Random -Minimum 1 -Maximum 1000000 }
New-Item -ItemType Directory -Force logs, build | Out-Null
if (-not (Test-Path work)) { vlib work | Out-Null }

# Bien dich + chay 1 testbench, tra ve $true neu in RESULT: PASS
function Run-Sim($rtlFile, $tbFile, $top, $quiet = $false) {
    $c = vlog -work work $rtlFile $tbFile | Out-String
    if ($c -match 'Errors: [1-9]') { Write-Host $c; return $false }
    $o = vsim -c $top "+SEED=$Seed" -do "run -all; quit -f" | Out-String
    if (-not $quiet) { $o -split "`n" | Where-Object { $_ -match 'FAIL:|checks per op|coverage|TOTAL' } |
        ForEach-Object { Write-Host "   $($_.Trim())" } }
    return ($o -match 'RESULT: PASS')
}

$ok = $true
Write-Host "Seed = $Seed"

# ---- chay binh thuong ----
$aluPass  = Run-Sim 'rtl\alu.v'  'tb\alu_tb.v'  'alu_tb'
$fifoPass = Run-Sim 'rtl\fifo.v' 'tb\fifo_tb.v' 'fifo_tb'
Write-Host ("ALU  : " + $(if ($aluPass)  { 'PASS' } else { 'FAIL' }))
Write-Host ("FIFO : " + $(if ($fifoPass) { 'PASS' } else { 'FAIL' }))
if (-not ($aluPass -and $fifoPass)) { $ok = $false }

# ---- loi cai co y: testbench phai bao FAIL ----
if ($Mutate) {
    $mutants = @(
        @{ name='ALU  xor->or';        src='rtl\alu.v';  top='alu_tb';  tb='tb\alu_tb.v';  from='a ^ b';                  to='a | b' },
        @{ name='ALU  sub->add';       src='rtl\alu.v';  top='alu_tb';  tb='tb\alu_tb.v';  from='a - b';                  to='a + b' },
        @{ name='ALU  zero bo bit31';  src='rtl\alu.v';  top='alu_tb';  tb='tb\alu_tb.v';  from='(result == 32''d0)';      to='(result[30:0] == 31''d0)' },
        @{ name='FIFO bo chan ghi';    src='rtl\fifo.v'; top='fifo_tb'; tb='tb\fifo_tb.v'; from='wr_en && !full';         to='wr_en' },
        @{ name='FIFO bo chan doc';    src='rtl\fifo.v'; top='fifo_tb'; tb='tb\fifo_tb.v'; from='rd_en && !empty';        to='rd_en' },
        @{ name='FIFO full sai';       src='rtl\fifo.v'; top='fifo_tb'; tb='tb\fifo_tb.v'; from='wptr[AW] != rptr[AW]';   to='wptr[AW] == rptr[AW]' }
    )
    Write-Host "--- Fault injection ---"
    foreach ($m in $mutants) {
        $text = Get-Content $m.src -Raw
        if (-not $text.Contains($m.from)) { Write-Host "$($m.name): KHONG TIM THAY '$($m.from)'"; $ok = $false; continue }
        $mf = "build\mut.v"
        $text.Replace($m.from, $m.to) | Set-Content $mf
        $pass = Run-Sim $mf $m.tb $m.top $true
        if ($pass) { Write-Host "$($m.name): MISSED (testbench khong bat duoc)"; $ok = $false }
        else       { Write-Host "$($m.name): CAUGHT" }
    }
}

Write-Host "=============================="
if ($ok) { Write-Host "OVERALL: PASS" -ForegroundColor Green; exit 0 }
else     { Write-Host "OVERALL: FAIL" -ForegroundColor Red;   exit 1 }
