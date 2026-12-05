let ssd = sys disks | get 0;
let percent = (($ssd.total - $ssd.free) / $ssd.total) | math round --precision 3;
$"($percent * 100)% \(($ssd.total - $ssd.free)/($ssd.total)\)" | print
