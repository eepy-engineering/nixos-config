let ssd = sys disks | get 0;
let percent = (($ssd.total - $ssd.free) / $ssd.total) * 100 | math round --precision 1;
$"($percent)% \(($ssd.total - $ssd.free)/($ssd.total)\)" | print
