@echo off
chcp 65001 > nul
echo Configurando variáveis de ambiente para o n8n...

set NODE_FUNCTION_ALLOW_EXTERNAL=cheerio
set NODE_FUNCTION_ALLOW_BUILTIN=url
set NODE_OPTIONS=--dns-result-order=ipv4first

echo Iniciando o n8n...
call n8n start

pause