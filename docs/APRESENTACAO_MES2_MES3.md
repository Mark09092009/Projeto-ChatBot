# Apresentação Consolidada — Meses 2 e 3

> **Documento-base para apresentação e montagem dos slides.** Revise os trechos
> `[Preencher com...]` e confirme os itens marcados como pendentes antes de
> apresentar. Não declare como testado em produção algo que ainda não foi
> verificado com uma conta autorizada.

## 1. Capa / Identificação

**Projeto:** NexIFPI — Assistente virtual do Departamento de Pessoal do IFPI  
**Apresentação:** Consolidação das etapas dos Meses 2 e 3  
**Equipe:** [Preencher com nomes dos integrantes e respectivas funções]  
**Disciplina:** [Preencher com o nome da disciplina]  
**Professor(a):** [Preencher com o nome do(a) professor(a)]  
**Instituição:** Instituto Federal do Piauí (IFPI)  
**Turma/curso:** [Preencher com turma e curso]  
**Data:** [Preencher com a data da apresentação]  
**Repositório / demonstração:** [Preencher com URL ou instrução de acesso]

## 2. Objetivo da apresentação

Esta apresentação reúne em um único material as entregas parciais planejadas
para os Meses 2 e 3. O propósito é mostrar a evolução da estrutura inicial do
sistema — estimada em aproximadamente **30%** na etapa anterior — para um
**protótipo funcional avançado**, cuja meta é demonstrar pelo menos **70%** do
escopo previsto.

O percentual é uma estimativa de andamento, não uma medida automática do
código. Antes de apresentá-lo como resultado, a equipe deve preencher a
medição abaixo e demonstrar os fluxos correspondentes:

- **Percentual demonstrado nesta apresentação:** [Preencher com X%]
- **Critério de cálculo:** [Preencher com itens concluídos ÷ itens planejados,
  pesos por módulo ou critério definido pela disciplina]
- **Evidências:** [Preencher com telas, testes, gravação e/ou demonstração ao
  vivo]

O objetivo não é afirmar que o sistema está pronto para produção, mas
demonstrar uma aplicação navegável, conectada ao banco e com funcionalidades
principais operando de ponta a ponta.

## 3. Visão geral do sistema

O **NexIFPI** é uma aplicação multiplataforma para apoiar estudantes e
servidores na consulta de informações do Departamento de Pessoal do IFPI. O
usuário pode conversar com uma IA alimentada por informações do site oficial do
IFPI, consultar perguntas frequentes e localizar horários acadêmicos
publicados. No Chat, a integração com a IA é orquestrada pelo n8n.
Administradores autenticados podem gerenciar o conteúdo de FAQ e os metadados
dos horários.

### Módulos principais

- **Chat:** interface de conversa com correspondência de perguntas do FAQ,
  busca de horários cadastrados e conversa com uma IA alimentada por
  informações do site oficial do IFPI, com integração orquestrada pelo n8n.
- **FAQ:** consulta por categorias e busca; respostas podem conter links
  clicáveis.
- **Horários:** consulta e filtragem de turmas e abertura do PDF hospedado no
  Google Drive.
- **Administração:** autenticação administrativa e painel para criar, editar,
  reordenar ou excluir entradas de FAQ e cadastrar, editar ou excluir horários.
- **Tema e navegação:** interface Material 3, adaptação a diferentes larguras e
  navegação para as telas principais e administrativas.

### Arquitetura em alto nível

```text
Estudante / Administrador
            |
            v
Front-end Flutter (Dart; Android, iOS e Flutter Web)
     |                         | Chat
     v                         v
Firebase Authentication   n8n (orquestração)
     |                         |
     v                         v
Cloud Firestore         IA com informações do
     |                  site oficial do IFPI
     +-- FAQ/horários
     +-- admins e regras
     |
     v
Google Drive (PDFs)
```

- **Front-end:** Flutter e Dart, com telas, widgets reutilizáveis e tema
  Material 3.
- **Autenticação:** Firebase Authentication para a sessão do administrador.
- **Banco de dados / back-end gerenciado:** Cloud Firestore. Os serviços Dart
  consultam as coleções e recebem atualizações por streams.
- **Chat com IA:** o front-end encaminha as mensagens ao n8n, que orquestra a
  chamada à IA. A IA utiliza informações do site oficial do IFPI para compor
  as respostas.
- **Arquivos de horários:** Google Drive. O Firestore guarda o link e os
  metadados; o aplicativo não envia os bytes do PDF ao Firebase Storage.
- **Plataforma web:** Flutter Web. Há também um protótipo de interface em
  HTML/CSS em `docs/Prototipo-de-interface.html`; a aplicação funcional atual
  é implementada em Flutter, não como um conjunto independente de páginas
  HTML/CSS.

## 4. Desenvolvimento do Banco de Dados

### Modelagem conceitual e estrutura em uso

O projeto possui uma proposta relacional documentada em
`docs/Modelagem_BD_Sistema_IFPI.md`, com entidades acadêmicas como campus,
curso, período letivo, turma, disciplina, professor, sala e aula. Essa proposta
é um artefato de modelagem e **não deve ser apresentada como se já fosse o
banco relacional conectado à aplicação**.

Na aplicação atual, a persistência utilizada é o **Cloud Firestore**, um banco
NoSQL organizado em coleções e documentos:

| Coleção | Conteúdo principal | Uso |
|---|---|---|
| `faq` | `pergunta`, `resposta`, `categoria`, `ordem`, `atualizadoEm` | Conteúdo consultado pelo FAQ e pela correspondência do chatbot; gerenciado pelo administrador. |
| `horarios` | `serie` ou `periodo`, `curso`, `sala`, `anoLetivo`, `nomeArquivo`, `url`, `atualizadoEm`, `atualizadoPor` | Metadados e link do PDF de cada turma/período. |
| `admins` | Documento identificado pelo UID; inclui `role` e `ativo` | Verificação da autorização administrativa. A criação e manutenção do acesso são controladas fora do fluxo público do app. |

### Relacionamentos e regras de negócio

- Cada documento de `horarios` representa uma turma/período em um período
  letivo e referencia o PDF por URL.
- Um horário deve identificar **uma série (1 a 3) ou um período de curso
  superior**, nunca ambos ao mesmo tempo.
- `anoLetivo` é uma string no formato `AAAA.1` ou `AAAA.2`.
- A série é opcional para acomodar cursos superiores; nesses casos é informado
  `periodo`.
- Os registros de FAQ possuem categoria e ordem para organização e exibição.
- As regras do Firestore permitem leitura pública das coleções de FAQ e
  horários e restringem criação, edição e exclusão a administradores
  autorizados.

### Ajustes realizados durante o desenvolvimento

- O armazenamento dos PDFs foi direcionado ao Google Drive; no Firestore ficam
  somente os metadados e a URL HTTPS de compartilhamento.
- O período letivo foi padronizado como string, preservando valores como
  `2026.1` e `2026.2`; há compatibilidade de leitura com registros numéricos
  antigos, se encontrados.
- A leitura normaliza valores legados de sala que tenham sido gravados como
  número, sem exigir migração ou apagar documentos.
- O cadastro passou a aceitar série ou período de curso, para atender também
  cursos superiores.
- As regras foram ajustadas para validar os campos e manter a autorização
  administrativa.

### Status da conexão

O aplicativo inicializa o Firebase com as opções da plataforma e consulta as
coleções por meio dos serviços de Firestore. As listas de FAQ e horários usam
streams para refletir alterações recebidas do banco.

- **Projeto Firebase configurado:** `nexifpi` [Confirmar no Console antes da
  apresentação].
- **Banco usado pelo aplicativo:** `default` [Confirmar o ID selecionado no
  Console e na configuração atual].
- **Leitura:** [Anexar evidência recente da consulta a `faq` e `horarios`].
- **Escrita como administrador:** [Validar com uma conta autorizada; não
  apresentar como testada até executar o fluxo].
- **Acesso aos PDFs:** depende de o arquivo no Google Drive estar compartilhado
  para leitura por quem possui o link. A URL válida, por si só, não comprova a
  permissão do arquivo.

## 5. Estrutura Inicial do Front-end

### Protótipo e aplicação

- Existe um protótipo visual em HTML/CSS em
  `docs/Prototipo-de-interface.html`, útil para explicar a concepção inicial
  de layout.
- A aplicação executável foi desenvolvida em Flutter/Dart, com suporte a
  Flutter Web e às plataformas móveis configuradas.
- Não descreva as telas funcionais como páginas HTML/CSS independentes: no
  navegador, a interface é renderizada pelo Flutter Web.

### Telas e navegação existentes

- **Início / chat:** `lib/screens/home_screen.dart` e telas relacionadas ao
  chat.
- **FAQ:** `lib/screens/faq_screen.dart`.
- **Consulta de horários:** `lib/screens/horarios_screen.dart`.
- **Login administrativo:** `lib/screens/admin_login_screen.dart`.
- **Painel administrativo:** `lib/screens/admin_panel_screen.dart`.
- **Visualização/abertura de PDF:** `lib/screens/pdf_viewer_screen.dart` e
  abertura de links por `url_launcher`.
- **Tema:** centralizado em `lib/theme/app_theme.dart`.

### Layout e refinamentos de usabilidade

- Tema baseado em Material 3 e paleta institucional predominantemente verde.
- Componentes responsivos para telas menores e maiores.
- Estados de carregamento, vazio e erro nas consultas, quando implementados
  pela tela correspondente.
- FAQ organizado por categorias e com suporte a busca.
- Links apresentados em respostas podem ser tocados para abrir o destino.
- Formulários administrativos permitem incluir e editar informações.
- Os detalhes visuais e a acessibilidade efetivamente demonstrados devem ser
  conferidos na versão executada: [Preencher com observações da equipe].

## 6. Integração Front-end + Back-end

### Como a comunicação funciona

1. A inicialização da aplicação configura o Firebase para a plataforma atual.
2. `AuthService` utiliza Firebase Authentication e verifica o documento do
   usuário na coleção `admins` para determinar se ele tem permissão de
   administrador.
3. `FaqService` consulta a coleção `faq`, oferece leitura em tempo real e
   implementa operações administrativas de criação, edição, ordenação e
   exclusão.
4. `HorariosService` consulta a coleção `horarios` e oferece operações
   administrativas para criar, editar e excluir metadados.
5. As regras do Firestore são a barreira de autorização do banco; ocultar uma
   tela ou botão não substitui essas regras.
6. Para abrir um PDF, o aplicativo usa a URL guardada no documento e
   `url_launcher`. O Drive mantém o arquivo e sua permissão de compartilhamento.
7. No Chat, o front-end envia a mensagem ao n8n, que orquestra a chamada à IA.
   A IA utiliza informações do site oficial do IFPI, e o retorno é apresentado
   na conversa.

### Evolução das funcionalidades dinâmicas

- Conteúdo de FAQ e horários deixa de ser apenas estático na interface e passa
  a vir das coleções do Firestore.
- Os streams atualizam as listas quando os dados mudam no banco.
- O Chat combina a correspondência de perguntas do FAQ e o reconhecimento de
  consultas de horário com a conversa com uma IA integrada via n8n, que utiliza
  informações do site oficial do IFPI.
- O administrador pode manter o conteúdo sem alterar o código do aplicativo,
  desde que esteja autenticado, autorizado pelas regras e conectado.

### Conexão completa: o que demonstrar

Para afirmar que a integração está completa no ambiente de apresentação, mostre
evidências de leitura das duas coleções e execute uma escrita autorizada:

1. Consultar FAQ carregado do Firestore.
2. Consultar horários carregados do Firestore.
3. Entrar com uma conta admin de teste.
4. Criar ou editar um registro de teste e observar a atualização da listagem.
5. Abrir um link de PDF com compartilhamento configurado.

**Resultado do ensaio no ambiente da apresentação:** [Preencher com data,
ambiente e resultado].

## 7. Funcionalidades Implementadas

### Funcionalidades disponíveis no código

- Navegação entre chat, FAQ e consulta de horários.
- Login administrativo com Firebase Authentication e proteção de rotas do
  painel.
- Consulta de FAQ por categoria, busca e exibição de respostas com links.
- Operações administrativas para criar, editar, ordenar e excluir FAQ.
- Consulta e filtragem de horários publicados.
- Cadastro administrativo de horários com curso, sala, período letivo e
  identificador de turma por série ou período.
- Validação do formato do ano letivo e do padrão do nome do PDF.
- Armazenamento da URL de compartilhamento do Google Drive e dos metadados no
  Firestore, sem upload para Firebase Storage.
- Edição de horários e confirmação antes de substituir ou excluir registros,
  conforme o fluxo do painel.
- Abertura do PDF pelo link HTTPS.
- Chat com correspondência de perguntas do FAQ, busca de horários e conversa
  com uma IA que utiliza informações do site oficial do IFPI, via n8n.
- Regras de segurança do Firestore para separar leitura pública de escrita
  administrativa.
- Testes automatizados focados em parsing, períodos, links e comportamento de
  interface.

### Fluxos ponta a ponta para demonstrar

1. **Estudante — FAQ:** abrir o FAQ, localizar uma pergunta, abrir a resposta e
   tocar em um link.
2. **Estudante — horário:** filtrar uma turma, abrir o PDF hospedado no Drive e
   retornar ao sistema.
3. **Estudante — chat:** conversar com a IA pelo chat, cuja integração é
   orquestrada pelo n8n e cujas respostas utilizam informações do site oficial
   do IFPI; também é possível consultar FAQ e horários pelo fluxo disponível.
4. **Administrador — FAQ:** autenticar, criar ou editar uma pergunta e conferir
   sua exibição na área pública.
5. **Administrador — horário:** autenticar, cadastrar ou editar os metadados e
   o link do Drive, confirmar a atualização da lista e excluir um registro de
   teste se apropriado.

### Percentual aproximado

- **Marco da apresentação anterior:** aproximadamente 30% — estrutura inicial,
  conforme o planejamento do grupo.
- **Meta consolidada dos Meses 2 e 3:** no mínimo 70% do escopo demonstrável.
- **Percentual real a apresentar:** [Preencher após verificar os requisitos
  planejados e as evidências].
- **Cálculo sugerido:** `itens concluídos e demonstráveis ÷ itens previstos ×
  100`. Definam previamente se cada item tem o mesmo peso ou se os módulos
  possuem pesos diferentes.

Não conte como concluído um fluxo que só existe visualmente, mas ainda não foi
validado com o serviço, as permissões e os dados reais.

## 8. Testes e Validação com Usuários

### Validações técnicas já registradas

Na validação de código anterior a este documento, foram executados com sucesso:

- `flutter analyze` — sem problemas reportados.
- `flutter test` — testes automatizados aprovados.
- `flutter build web` — compilação web concluída.

Esses resultados verificam análise estática, testes automatizados e compilação;
**não substituem** testes de aceitação com usuários nem comprovam, sozinhos, a
leitura e escrita no Firebase de produção.

### Testes manuais a registrar

| Cenário | Ambiente/conta | Resultado | Evidência |
|---|---|---|---|
| Leitura pública de FAQ | [Preencher] | [Aprovado / falhou / pendente] | [Print ou vídeo] |
| Leitura pública de horários | [Preencher] | [Aprovado / falhou / pendente] | [Print ou vídeo] |
| Login de administrador autorizado | [Preencher sem expor senha] | [Aprovado / falhou / pendente] | [Print ou vídeo] |
| Bloqueio de usuário sem permissão | [Preencher] | [Aprovado / falhou / pendente] | [Print ou vídeo] |
| Criação/edição de FAQ | [Preencher] | [Aprovado / falhou / pendente] | [Print ou vídeo] |
| Cadastro/edição de horário | [Preencher] | [Aprovado / falhou / pendente] | [Print ou vídeo] |
| Abertura de PDF compartilhado | [Preencher] | [Aprovado / falhou / pendente] | [Print ou vídeo] |
| Uso em celular e desktop | [Preencher] | [Aprovado / falhou / pendente] | [Print ou vídeo] |

### Problemas encontrados e correções

Registre os casos reais observados. Entre os pontos técnicos tratados durante o
desenvolvimento estão:

- **Permissão de leitura no Firestore:** revisar as regras aplicadas ao banco
  correto, mantendo escrita restrita a admins.
- **Identificador do banco Firestore:** confirmar que a aplicação e as regras
  se referem ao mesmo database ID.
- **Tipos de dados legados:** adaptar a leitura de sala numérica e período
  letivo antigo sem descartar registros válidos.
- **Cursos superiores:** permitir o identificador `periodo` sem exigir `serie`.
- **Links e Drive:** validar o formato do link; permissões de leitura precisam
  ser concedidas no próprio Google Drive.

**Problemas adicionais observados pelos usuários:** [Preencher com o problema,
causa, correção e evidência].

### Feedback dos usuários

- **Participantes e perfil:** [Preencher].
- **Tarefas solicitadas aos participantes:** [Preencher].
- **Feedback recebido:** [Preencher com comentários reais, sem inventar
  respostas].
- **Ajustes derivados do feedback:** [Preencher].

Se ainda não houve teste com usuários, declarar: **“A validação com usuários
está planejada e ainda não foi realizada.”**

## 9. Estado Atual do Projeto

### Pronto ou utilizável no protótipo

- Aplicação Flutter com versão web.
- Telas de chat, FAQ, horários, login e painel administrativo.
- Integração de código com Firebase Authentication e Cloud Firestore.
- Chat integrado ao n8n para conversar com uma IA que utiliza informações do
  site oficial do IFPI.
- Leitura dinâmica das coleções e regras de acesso no Firestore.
- Cadastro/edição dos metadados de horários e manutenção do FAQ pelo painel.
- Links para PDFs no Google Drive.
- Testes automatizados e build web aprovados na validação técnica registrada.

### Ainda precisa de confirmação ou implementação

- Validar os fluxos de escrita com uma conta administradora autorizada no
  ambiente que será demonstrado.
- Confirmar que os documentos reais da FAQ contêm informações oficiais
  revisadas e atualizadas.
- Confirmar o compartilhamento público de cada PDF no Google Drive.
- Realizar e documentar testes com usuários e em dispositivos reais.
- Conferir estados de rede, permissão negada e indisponibilidade no ambiente
  final.
- Avaliar requisitos que ainda não estejam implementados, como relatórios,
  exportação, histórico ou outras demandas do documento de requisitos.
- Definir publicação e manutenção do ambiente web, caso façam parte do escopo
  da disciplina.

**Limitações conhecidas para a apresentação:** [Preencher].

## 10. Desafios enfrentados e soluções

| Desafio | Solução adotada | Evidência / estado |
|---|---|---|
| Aplicação e regras precisavam apontar para o mesmo Firestore | Verificar projeto e database ID e aplicar as regras no banco correto | [Confirmar ambiente atual e anexar evidência] |
| Dados legados tinham tipos diferentes dos esperados | Normalizar a leitura onde necessário, preservando documentos existentes | Teste automatizado; [anexar registro de leitura real] |
| Não exigir série para cursos superiores | Modelar `serie` e `periodo` como alternativas mutuamente exclusivas | Código, validação e regras do Firestore |
| Hospedar PDFs sem Firebase Storage | Manter arquivos no Drive e salvar somente URL/metadados no Firestore | Demonstrar link compartilhado |
| Evitar exposição de operações administrativas | Firebase Authentication, verificação do documento admin e regras do banco | Demonstrar com conta autorizada e conta sem permissão |
| Tornar FAQ legível e links utilizáveis | Renderizar links seguros e oferecer indicação de sintaxe no formulário admin | Testes de widget e demonstração |

Acrescente dificuldades específicas da equipe, incluindo decisões de modelagem,
limitações de prazo e mudanças de escopo: [Preencher].

## 11. Próximos passos

1. Revisar a lista de requisitos e medir o percentual real de conclusão.
2. Conferir os dados e as permissões do Firebase no ambiente de apresentação.
3. Testar login, bloqueio de acesso, leitura, escrita, edição e exclusão com
   contas de teste autorizadas.
4. Revisar textos do FAQ com responsáveis para garantir precisão institucional.
5. Verificar os links do Drive em janela anônima ou conta sem acesso especial.
6. Realizar testes de usabilidade com estudantes/servidores e registrar
   observações.
7. Corrigir problemas encontrados e repetir análise, testes e build.
8. Preparar dados demonstrativos não sensíveis e um vídeo de contingência.
9. Priorizar os itens restantes do documento de requisitos e organizar o
   próximo ciclo.

**Prioridades acordadas para o próximo ciclo:** [Preencher com responsável e
prazo para cada item].

## 12. Checklist obrigatório da apresentação

### Conteúdo e evolução

- [ ] Identificar projeto, equipe, disciplina, professor e data.
- [ ] Explicar que os Meses 2 e 3 estão sendo apresentados em conjunto.
- [ ] Mostrar a evolução aproximada de 30% para a meta de protótipo avançado.
- [ ] Informar o percentual atual com critério e evidência, sem estimativa
      apresentada como dado medido.
- [ ] Resumir o escopo do sistema e seus usuários.

### Banco, arquitetura e integração

- [ ] Mostrar o banco conectado e identificar projeto e database ID corretos.
- [ ] Apresentar o modelo e diferenciar a proposta relacional da estrutura
      Firestore efetivamente utilizada.
- [ ] Mostrar as coleções `faq`, `horarios` e `admins`, sem expor dados
      pessoais, credenciais ou segredos.
- [ ] Explicar como o front-end Flutter conversa com Firebase Authentication e
      Cloud Firestore.
- [ ] Explicar o fluxo do Chat: front-end, n8n e IA com informações do site
      oficial do IFPI.
- [ ] Demonstrar funcionalidades dinâmicas com dados do banco.
- [ ] Explicar permissões: leitura pública do conteúdo e escrita administrativa.
- [ ] Demonstrar que PDFs ficam no Google Drive e que o Firestore guarda links
      e metadados.

### Interface e funcionalidades

- [ ] Mostrar o protótipo inicial HTML/CSS e esclarecer que a aplicação atual é
      Flutter Web.
- [ ] Navegar pelas telas de chat, FAQ, horários, login e painel.
- [ ] Demonstrar ao menos um fluxo de ponta a ponta para estudante.
- [ ] Demonstrar ao menos um fluxo administrativo, se houver conta autorizada.
- [ ] Mostrar série e período como opções adequadas a tipos diferentes de
      curso.
- [ ] Mostrar feedback de carregamento, vazio ou erro, conforme aplicável.
- [ ] Demonstrar o link de FAQ ou PDF abrindo corretamente.

### Qualidade e demonstração

- [ ] Apresentar evidência de `flutter analyze`, testes e build web.
- [ ] Apresentar evidência de teste manual; distinguir teste local de teste
      real no Firebase.
- [ ] Apresentar feedback real de usuários ou declarar que ainda não foi
      coletado.
- [ ] Confirmar protótipo funcional avançado com pelo menos 70% do escopo,
      segundo o critério acordado.
- [ ] Fazer demonstração prática ao vivo ou exibir vídeo previamente gravado.
- [ ] Preparar plano de contingência caso internet, Firebase ou projetor falhe.
- [ ] Não mostrar senhas, chaves, dados pessoais ou conteúdo administrativo
      sensível.
- [ ] Encerrar com limitações e próximos passos.

## 13. Roteiro sugerido da apresentação (slide a slide)

| Slide | Conteúdo | O que falar / mostrar |
|---|---|---|
| 1. Capa | NexIFPI, equipe, disciplina, professor e data | Apresentar o grupo e o tema. |
| 2. Contexto e problema | Necessidade atendida e usuários | Explicar que informações acadêmicas e administrativas precisam ser fáceis de consultar. Use dados reais do projeto; não invente estatísticas. |
| 3. Objetivo e evolução | Consolidação dos Meses 2 e 3; 30% → meta ≥70% | Explicar o que foi planejado, o que foi concluído e como o percentual foi calculado. |
| 4. Visão geral e arquitetura | Diagrama Flutter, Firebase Auth, Firestore, n8n, IA e Drive | Diferenciar front-end, serviços gerenciados, orquestração do Chat e hospedagem dos PDFs. |
| 5. Banco de dados | Modelo conceitual, coleções e documentos | Mostrar a proposta relacional como documentação e as coleções Firestore como banco atualmente integrado. |
| 6. Interface inicial e evolução | Protótipo HTML/CSS e telas atuais Flutter | Comparar a concepção visual inicial com as telas implementadas. |
| 7. Funcionalidades do estudante | Chat com IA via n8n, FAQ, busca de horários e abertura de PDF | Executar ou mostrar capturas dos fluxos públicos, destacando o uso de informações do site oficial do IFPI pela IA. |
| 8. Administração e segurança | Login, painel, edição e regras | Demonstrar com conta de teste; nunca revelar senha. Se não houver conta, usar vídeo ou capturas e declarar a limitação. |
| 9. Integração dinâmica | Consulta ao Firestore e atualização de listas | Mostrar dados reais não sensíveis e explicar o fluxo de atualização. |
| 10. Testes e validação | Análise, testes automatizados, build e testes manuais | Mostrar comandos/resultados e separar claramente evidência técnica de validação com usuários. |
| 11. Desafios e estado atual | Problemas, soluções e pendências | Destacar ajustes de tipos, permissões, Google Drive e cursos superiores. |
| 12. Próximos passos e encerramento | Prioridades do próximo ciclo e perguntas | Reforçar o resultado, limitações e próximos objetivos. |

### Orientação para demonstração ao vivo

1. Abrir o site já carregado e mostrar a página inicial.
2. No Chat, enviar uma mensagem e demonstrar a resposta da IA baseada em
   informações do site oficial do IFPI, via n8n.
3. Consultar uma resposta do FAQ e abrir um link.
4. Filtrar um horário e abrir o PDF em uma nova aba ou visualizador.
5. Se houver conta admin preparada, entrar, editar um registro de teste e mostrar
   a atualização da lista.
6. Voltar à visão geral e apresentar os testes e pendências.

Use apenas registros de demonstração aprovados e evite operações irreversíveis
em dados reais. Para a demonstração administrativa, prepare um registro
descartável ou um ambiente separado.

### Vídeo de contingência

Se a conexão ou o serviço falhar, reproduzir uma gravação curta, capturada
previamente no mesmo fluxo, incluindo:

- URL ou tela inicial;
- consulta pública;
- abertura de link/PDF;
- login administrativo sem exibir credenciais;
- criação ou edição de registro de teste;
- confirmação da atualização da lista.

**Local do vídeo:** [Preencher com caminho ou link acessível à equipe].

## 14. Dicas finais para a apresentação

- Ensaiem a apresentação com tempo cronometrado: [Preencher duração disponível].
- Comecem pelo problema e pelos usuários; depois expliquem tecnologia e
  arquitetura.
- Mostrem poucos fluxos completos em vez de percorrer todas as telas sem
  contexto.
- Tenham uma conta de teste autorizada e uma alternativa gravada; não anotem nem
  projetem senhas.
- Verifiquem previamente conexão, permissões, URLs do Drive, navegador,
  resolução do projetor e volume.
- Usem capturas recentes e ocultem dados pessoais.
- Não afirmem que o protótipo está em produção, que passou por teste de usuário
  ou que o banco está integralmente validado sem evidência.
- Se um fluxo falhar, expliquem o comportamento observado e a próxima ação; não
  simulem sucesso com dados fictícios.
- Deixem explícito o que é implementação, o que é protótipo visual e o que
  ainda está planejado.
- Reservem tempo para perguntas e mantenham este arquivo como referência para
  respostas técnicas.

---

**Revisão final da equipe:**  
Responsável pela revisão: [Preencher]  
Data da revisão: [Preencher]  
Pendências que precisam ser resolvidas antes da apresentação: [Preencher]
