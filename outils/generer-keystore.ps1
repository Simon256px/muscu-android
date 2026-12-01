# Genere la cle de signature de l'appli Muscu SUR TON PC et l'envoie dans les secrets GitHub.
# Le mot de passe est tape ici, jamais ecrit dans un fichier ni dans un message.
#
# Usage (PowerShell) :  .\outils\generer-keystore.ps1
# Resultat : %USERPROFILE%\Documents\muscu-keystore\muscu.keystore  (A SAUVEGARDER : cle USB, coffre de mots de passe...)

$ErrorActionPreference = 'Stop'
$repo  = 'Simon256px/muscu-android'
$alias = 'muscu'
$dir   = Join-Path $env:USERPROFILE 'Documents\muscu-keystore'
$ks    = Join-Path $dir 'muscu.keystore'

if (-not (Get-Command keytool -ErrorAction SilentlyContinue)) { throw "keytool introuvable (installe un JDK/JRE, ex. Eclipse Adoptium)." }
if (Test-Path $ks) { throw "$ks existe deja : je ne l'ecrase pas. Deplace-le ou supprime-le si tu es sur." }

function Read-Plain($prompt) {
  $s = Read-Host $prompt -AsSecureString
  $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
  try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
}
$p1 = Read-Plain 'Choisis un mot de passe pour la cle (12 caracteres minimum)'
$p2 = Read-Plain 'Retape le mot de passe'
if ($p1 -ne $p2) { throw 'Les deux mots de passe sont differents.' }
if ($p1.Length -lt 12) { throw 'Mot de passe trop court (12 minimum).' }

New-Item -ItemType Directory -Force -Path $dir | Out-Null
$env:MUSCU_KS_PASS = $p1
try {
  & keytool -genkeypair -v -keystore $ks -storetype PKCS12 -alias $alias -keyalg RSA -keysize 2048 -validity 10000 `
    -storepass:env MUSCU_KS_PASS -keypass:env MUSCU_KS_PASS -dname 'CN=Muscu, O=Simon256px, C=FR' | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'keytool a echoue.' }

  Write-Host "`nCle creee : $ks"
  Write-Host "SAUVEGARDE-LA maintenant en lieu sur, avec son mot de passe. Sans elle, impossible de mettre l'appli a jour."
  Write-Host "`nEmpreinte SHA-256 (publique, utile pour le plein ecran plus tard) :"
  & keytool -list -v -keystore $ks -alias $alias -storepass:env MUSCU_KS_PASS | Select-String 'SHA256:'

  $go = Read-Host "`nEnvoyer les 3 secrets dans GitHub ($repo) avec gh ? (o/n)"
  if ($go -match '^[oOyY]') {
    [Convert]::ToBase64String([IO.File]::ReadAllBytes($ks)) | gh secret set KEYSTORE_BASE64 --repo $repo
    $alias | gh secret set KEY_ALIAS --repo $repo
    $p1    | gh secret set KEYSTORE_PASSWORD --repo $repo
    Write-Host 'Secrets enregistres. Tu peux lancer le workflow : Actions > Compiler l''APK Muscu > Run workflow.'
  } else {
    Write-Host 'Pas d''envoi. Voir README (etape 2) pour les ajouter a la main.'
  }
} finally {
  Remove-Item Env:\MUSCU_KS_PASS -ErrorAction SilentlyContinue
  $p1 = $null; $p2 = $null
}
