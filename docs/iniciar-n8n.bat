@echo off
echo Configurando variaveis de ambiente para o n8n...

set NODE_FUNCTION_ALLOW_EXTERNAL=cheerio
set NODE_FUNCTION_ALLOW_EXTERNAL=url

echo Iniciando o n8n...
n8n

pause