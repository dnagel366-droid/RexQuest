$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/../addon"
Add-Type -AssemblyName System.Drawing
$img=[Drawing.Bitmap]::new("$PWD/../assets/Santa.png")
foreach($n in 256){
$b=[Drawing.Bitmap]::new($n,$n)
$g=[Drawing.Graphics]::FromImage($b)
$g.InterpolationMode='HighQualityBicubic'
$g.PixelOffsetMode='HighQuality'
$rect=[Drawing.Rectangle]::new(0,0,$n,$n)
if($n -eq 512){
$g.DrawImage($img,$rect)
$b.Save("$PWD/../assets/RexQuest-Logo.png",[Drawing.Imaging.ImageFormat]::Png)
}else{
$g.DrawImage($img,$rect,169,0,862,862,[Drawing.GraphicsUnit]::Pixel)
$b.RotateFlip('RotateNoneFlipY')
$d=$b.LockBits($rect,'ReadOnly','Format32bppArgb')
$a=[byte[]]::new(18+4*$n*$n)
$a[2]=2;$a[13]=1;$a[15]=1;$a[16]=32;$a[17]=8
[Runtime.InteropServices.Marshal]::Copy($d.Scan0,$a,18,$a.Length-18)
$b.UnlockBits($d)
[IO.File]::WriteAllBytes("$PWD/RexQuest/Media/UI/logo-santa.tga",$a)
}
$g.Dispose();$b.Dispose()
}
$img.Dispose()


