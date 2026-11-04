# Modelagem Inicial do Banco de Dados — Sistema de Informações do IFPI

## 0. Premissas e análise prévia

Antes de detalhar entidades, algumas decisões estruturais que orientam toda a modelagem:

- **Multi-campus desde o início**: `campus` é entidade própria. `curso` e `sala` se ligam diretamente a `campus`; `professor` se liga via tabela associativa N:N (`professor_campus`), pois um professor pode lecionar em mais de um campus; `turma` **não** tem FK direta para `campus` — ela herda o campus através do `curso`, evitando redundância e possível inconsistência (turma de campus diferente do curso).
- **Horário nunca é texto**: cada aula é uma linha na tabela `aula`, com FKs para turma, disciplina, professor, sala, dia da semana e período letivo, mais `hora_inicio`/`hora_fim`. As três formas de consulta (por turma, por professor, por sala) são apenas filtros diferentes sobre a mesma tabela — sem duplicar dado.
- **`dia_semana` como tabela de apoio** (não texto solto), para manter integridade referencial e permitir futura tradução/ordenação, em vez de strings livres como "Segunda-feira".
- **Chatbot é majoritariamente stateless para o MVP**: o n8n e a IA processam a pergunta em tempo real; não é necessário persistir perguntas/respostas para o sistema funcionar. As tabelas de conversa/mensagem/log são úteis para histórico e auditoria, mas são **opcionais (Fase 2)** — detalhado na seção G.
- **Administrador com "tipo" simples**: em vez de criar já uma estrutura de papéis/permissões (RBAC completo), uso uma coluna `tipo` com poucos valores fixos. Isso atende ao pedido "não torne excessivamente complexo agora", mas está isolado o suficiente para evoluir para uma tabela `papel`/`permissao` no futuro sem quebrar o que já existe.
- **Disciplina compartilhada entre cursos**: uma disciplina como "Banco de Dados" pode existir em mais de um curso. Por isso `curso` e `disciplina` se relacionam N:N via `curso_disciplina`, em vez de colocar `curso_id` diretamente em `disciplina` (o que impediria reuso e geraria duplicação de disciplinas com o mesmo nome).

---

## A. Entidades

| Entidade | Finalidade |
|---|---|
| `campus` | Unidade física do IFPI (permite expansão multi-campus). |
| `curso` | Curso ofertado em um campus (ex.: Técnico em Informática). |
| `periodo_letivo` | Ano/semestre letivo (ex.: 2026/1), com status. |
| `turma` | Turma de um curso em um período letivo (ex.: 3º Ano Informática para Internet). |
| `disciplina` | Componente curricular (ex.: Banco de Dados). |
| `curso_disciplina` | Associa quais disciplinas compõem cada curso (N:N). |
| `professor` | Docente do IFPI. |
| `professor_campus` | Associa em quais campi um professor pode lecionar (N:N). |
| `sala` | Sala/laboratório físico, vinculado a um campus. |
| `dia_semana` | Tabela de apoio com os dias da semana (evita texto livre). |
| `aula` | Entidade central: uma ocorrência de aula, ligando turma + disciplina + professor + sala + dia + horário + período letivo. |
| `administrador` | Usuário com login, responsável por manter os dados estruturados. |
| `conversa_chatbot` *(opcional/Fase 2)* | Agrupa as mensagens de uma sessão de chat. |
| `mensagem_chatbot` *(opcional/Fase 2)* | Cada pergunta do usuário ou resposta da IA. |
| `log_integracao_n8n` *(opcional/Fase 2)* | Rastro técnico das chamadas ao n8n para auditoria/depuração. |

---

## B. Atributos por entidade

### campus
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| nome | VARCHAR(150) | Sim | — | — | — |
| sigla | VARCHAR(20) | Sim | — | — | UNIQUE |
| cidade | VARCHAR(100) | Não | — | — | — |
| criado_em | TIMESTAMP | Sim | — | — | DEFAULT now() |

### curso
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| nome | VARCHAR(150) | Sim | — | — | — |
| campus_id | INTEGER | Sim | — | campus | — |
| nivel | VARCHAR(50) | Não | — | — | ex.: "técnico integrado", "superior" |
| — | — | — | — | — | UNIQUE(nome, campus_id) |

### periodo_letivo
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| ano | SMALLINT | Sim | — | — | — |
| semestre | SMALLINT | Sim | — | — | CHECK (1 ou 2) |
| data_inicio | DATE | Não | — | — | — |
| data_fim | DATE | Não | — | — | — |
| status | VARCHAR(20) | Sim | — | — | DEFAULT 'planejado'; CHECK ∈ {planejado, ativo, encerrado} |
| — | — | — | — | — | UNIQUE(ano, semestre) |

### turma
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| nome | VARCHAR(100) | Sim | — | — | ex.: "3º Ano Informática para Internet" |
| curso_id | INTEGER | Sim | — | curso | — |
| periodo_letivo_id | INTEGER | Sim | — | periodo_letivo | — |
| turno | VARCHAR(20) | Não | — | — | CHECK ∈ {matutino, vespertino, noturno} |
| — | — | — | — | — | UNIQUE(nome, curso_id, periodo_letivo_id) |

### disciplina
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| nome | VARCHAR(150) | Sim | — | — | UNIQUE |
| carga_horaria | SMALLINT | Não | — | — | em horas |

### curso_disciplina
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| curso_id | INTEGER | Sim | — | curso | — |
| disciplina_id | INTEGER | Sim | — | disciplina | — |
| — | — | — | — | — | UNIQUE(curso_id, disciplina_id) |

### professor
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| nome | VARCHAR(150) | Sim | — | — | — |
| email | VARCHAR(150) | Não | — | — | UNIQUE |
| status | VARCHAR(20) | Sim | — | — | DEFAULT 'ativo'; CHECK ∈ {ativo, inativo} |
| criado_em | TIMESTAMP | Sim | — | — | DEFAULT now() |

### professor_campus
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| professor_id | INTEGER | Sim | Sim (composta) | professor | — |
| campus_id | INTEGER | Sim | Sim (composta) | campus | — |

### sala
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| nome | VARCHAR(50) | Sim | — | — | ex.: "Laboratório 01" |
| campus_id | INTEGER | Sim | — | campus | — |
| capacidade | SMALLINT | Não | — | — | — |
| tipo | VARCHAR(30) | Não | — | — | ex.: "laboratório", "sala comum" |
| — | — | — | — | — | UNIQUE(nome, campus_id) |

### dia_semana
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SMALLINT | Sim | Sim | — | valores 1–7 |
| nome | VARCHAR(15) | Sim | — | — | UNIQUE |

### aula
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| turma_id | INTEGER | Sim | — | turma | — |
| disciplina_id | INTEGER | Sim | — | disciplina | — |
| professor_id | INTEGER | Sim | — | professor | — |
| sala_id | INTEGER | Sim | — | sala | — |
| dia_semana_id | SMALLINT | Sim | — | dia_semana | — |
| periodo_letivo_id | INTEGER | Sim | — | periodo_letivo | — |
| hora_inicio | TIME | Sim | — | — | — |
| hora_fim | TIME | Sim | — | — | CHECK (hora_fim > hora_inicio) |
| — | — | — | — | — | ver restrições anti-conflito na seção F/G |

### administrador
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | SERIAL | Sim | Sim | — | — |
| nome | VARCHAR(150) | Sim | — | — | — |
| email | VARCHAR(150) | Sim | — | — | UNIQUE |
| senha_hash | VARCHAR(255) | Sim | — | — | hash (ex.: bcrypt), nunca texto puro |
| tipo | VARCHAR(30) | Sim | — | — | DEFAULT 'geral'; CHECK ∈ {geral, horarios, academico} |
| status | VARCHAR(20) | Sim | — | — | DEFAULT 'ativo'; CHECK ∈ {ativo, inativo} |
| criado_em | TIMESTAMP | Sim | — | — | DEFAULT now() |
| atualizado_em | TIMESTAMP | Não | — | — | atualizado por trigger/aplicação |

### conversa_chatbot *(opcional)*
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | UUID | Sim | Sim | — | DEFAULT gen_random_uuid() |
| iniciado_em | TIMESTAMP | Sim | — | — | DEFAULT now() |
| canal | VARCHAR(30) | Não | — | — | ex.: "web", "app" |

### mensagem_chatbot *(opcional)*
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | BIGSERIAL | Sim | Sim | — | — |
| conversa_id | UUID | Sim | — | conversa_chatbot | — |
| remetente | VARCHAR(10) | Sim | — | — | CHECK ∈ {usuario, ia} |
| conteudo | TEXT | Sim | — | — | — |
| fonte_dados | TEXT | Não | — | — | origem usada pela IA (link, trecho) |
| criado_em | TIMESTAMP | Sim | — | — | DEFAULT now() |

### log_integracao_n8n *(opcional)*
| Campo | Tipo | Obrigatório | PK | FK | Restrições |
|---|---|---|---|---|---|
| id | BIGSERIAL | Sim | Sim | — | — |
| mensagem_id | BIGINT | Não | — | mensagem_chatbot | — |
| execucao_id | VARCHAR(100) | Não | — | — | id de execução no n8n |
| status | VARCHAR(20) | Não | — | — | ex.: "sucesso", "erro" |
| detalhes | JSONB | Não | — | — | payload/erro bruto |
| criado_em | TIMESTAMP | Sim | — | — | DEFAULT now() |

---

## C. Relacionamentos e cardinalidades

- `campus` 1:N `curso` — um campus tem vários cursos; cada curso pertence a um único campus.
- `campus` 1:N `sala` — um campus tem várias salas; cada sala pertence a um único campus.
- `campus` N:N `professor` (via `professor_campus`) — um professor pode atuar em vários campi; um campus tem vários professores.
- `curso` 1:N `turma` — um curso tem várias turmas; cada turma pertence a um único curso.
- `curso` N:N `disciplina` (via `curso_disciplina`) — um curso tem várias disciplinas; uma disciplina pode compor vários cursos.
- `periodo_letivo` 1:N `turma` — cada turma existe dentro de um período letivo específico.
- `periodo_letivo` 1:N `aula` — cada aula pertence a um período letivo.
- `turma` 1:N `aula` — uma turma tem várias aulas; cada aula pertence a uma única turma.
- `disciplina` 1:N `aula` — uma disciplina aparece em várias aulas; cada aula é de uma única disciplina.
- `professor` 1:N `aula` — um professor tem várias aulas; cada aula tem um único professor.
- `sala` 1:N `aula` — uma sala recebe várias aulas; cada aula ocorre em uma única sala.
- `dia_semana` 1:N `aula` — cada aula ocorre em um único dia da semana.
- `conversa_chatbot` 1:N `mensagem_chatbot` *(opcional)*.
- `mensagem_chatbot` 1:N `log_integracao_n8n` *(opcional)*.

---

## D. Diagrama Entidade-Relacionamento (Mermaid)

```mermaid
erDiagram
    CAMPUS ||--o{ CURSO : possui
    CAMPUS ||--o{ SALA : possui
    CAMPUS ||--o{ PROFESSOR_CAMPUS : lotado_em
    PROFESSOR ||--o{ PROFESSOR_CAMPUS : atua_em

    CURSO ||--o{ TURMA : oferece
    CURSO ||--o{ CURSO_DISCIPLINA : contem
    DISCIPLINA ||--o{ CURSO_DISCIPLINA : compoe

    PERIODO_LETIVO ||--o{ TURMA : define
    PERIODO_LETIVO ||--o{ AULA : ocorre_em

    TURMA ||--o{ AULA : possui
    DISCIPLINA ||--o{ AULA : referente_a
    PROFESSOR ||--o{ AULA : ministra
    SALA ||--o{ AULA : sedia
    DIA_SEMANA ||--o{ AULA : ocorre_no_dia

    CAMPUS {
        int id PK
        string nome
        string sigla
        string cidade
    }
    CURSO {
        int id PK
        string nome
        int campus_id FK
        string nivel
    }
    PERIODO_LETIVO {
        int id PK
        smallint ano
        smallint semestre
        date data_inicio
        date data_fim
        string status
    }
    TURMA {
        int id PK
        string nome
        int curso_id FK
        int periodo_letivo_id FK
        string turno
    }
    DISCIPLINA {
        int id PK
        string nome
        smallint carga_horaria
    }
    CURSO_DISCIPLINA {
        int id PK
        int curso_id FK
        int disciplina_id FK
    }
    PROFESSOR {
        int id PK
        string nome
        string email
        string status
    }
    PROFESSOR_CAMPUS {
        int professor_id PK,FK
        int campus_id PK,FK
    }
    SALA {
        int id PK
        string nome
        int campus_id FK
        smallint capacidade
        string tipo
    }
    DIA_SEMANA {
        smallint id PK
        string nome
    }
    AULA {
        int id PK
        int turma_id FK
        int disciplina_id FK
        int professor_id FK
        int sala_id FK
        smallint dia_semana_id FK
        int periodo_letivo_id FK
        time hora_inicio
        time hora_fim
    }
    ADMINISTRADOR {
        int id PK
        string nome
        string email
        string senha_hash
        string tipo
        string status
    }
```

**Diagrama opcional — módulo do ChatBot (Fase 2):**

```mermaid
erDiagram
    CONVERSA_CHATBOT ||--o{ MENSAGEM_CHATBOT : contem
    MENSAGEM_CHATBOT ||--o{ LOG_INTEGRACAO_N8N : gera

    CONVERSA_CHATBOT {
        uuid id PK
        timestamp iniciado_em
        string canal
    }
    MENSAGEM_CHATBOT {
        bigint id PK
        uuid conversa_id FK
        string remetente
        text conteudo
        text fonte_dados
    }
    LOG_INTEGRACAO_N8N {
        bigint id PK
        bigint mensagem_id FK
        string execucao_id
        string status
        jsonb detalhes
    }
```

---

## E. Modelo relacional (tabelas, PKs e FKs)

```
campus(id PK, nome, sigla, cidade, criado_em)

curso(id PK, nome, campus_id FK -> campus.id, nivel)

periodo_letivo(id PK, ano, semestre, data_inicio, data_fim, status)

turma(id PK, nome, curso_id FK -> curso.id, periodo_letivo_id FK -> periodo_letivo.id, turno)

disciplina(id PK, nome, carga_horaria)

curso_disciplina(id PK, curso_id FK -> curso.id, disciplina_id FK -> disciplina.id)

professor(id PK, nome, email, status, criado_em)

professor_campus(professor_id FK -> professor.id, campus_id FK -> campus.id, PK(professor_id, campus_id))

sala(id PK, nome, campus_id FK -> campus.id, capacidade, tipo)

dia_semana(id PK, nome)

aula(id PK, turma_id FK -> turma.id, disciplina_id FK -> disciplina.id,
     professor_id FK -> professor.id, sala_id FK -> sala.id,
     dia_semana_id FK -> dia_semana.id, periodo_letivo_id FK -> periodo_letivo.id,
     hora_inicio, hora_fim)

administrador(id PK, nome, email, senha_hash, tipo, status, criado_em, atualizado_em)

-- opcionais / Fase 2
conversa_chatbot(id PK, iniciado_em, canal)
mensagem_chatbot(id PK, conversa_id FK -> conversa_chatbot.id, remetente, conteudo, fonte_dados, criado_em)
log_integracao_n8n(id PK, mensagem_id FK -> mensagem_chatbot.id, execucao_id, status, detalhes, criado_em)
```

---

## F. SQL DDL (PostgreSQL)

```sql
-- Extensões necessárias
CREATE EXTENSION IF NOT EXISTS pgcrypto;   -- para gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS btree_gist; -- para EXCLUDE constraints com colunas comuns

-- =========================
-- Núcleo acadêmico
-- =========================

CREATE TABLE campus (
    id          SERIAL PRIMARY KEY,
    nome        VARCHAR(150) NOT NULL,
    sigla       VARCHAR(20)  NOT NULL UNIQUE,
    cidade      VARCHAR(100),
    criado_em   TIMESTAMP    NOT NULL DEFAULT now()
);

CREATE TABLE curso (
    id          SERIAL PRIMARY KEY,
    nome        VARCHAR(150) NOT NULL,
    campus_id   INTEGER      NOT NULL REFERENCES campus(id),
    nivel       VARCHAR(50),
    UNIQUE (nome, campus_id)
);

CREATE TABLE periodo_letivo (
    id           SERIAL PRIMARY KEY,
    ano          SMALLINT NOT NULL,
    semestre     SMALLINT NOT NULL CHECK (semestre IN (1, 2)),
    data_inicio  DATE,
    data_fim     DATE,
    status       VARCHAR(20) NOT NULL DEFAULT 'planejado'
                 CHECK (status IN ('planejado', 'ativo', 'encerrado')),
    UNIQUE (ano, semestre)
);

CREATE TABLE turma (
    id                  SERIAL PRIMARY KEY,
    nome                VARCHAR(100) NOT NULL,
    curso_id            INTEGER NOT NULL REFERENCES curso(id),
    periodo_letivo_id   INTEGER NOT NULL REFERENCES periodo_letivo(id),
    turno               VARCHAR(20) CHECK (turno IN ('matutino', 'vespertino', 'noturno')),
    UNIQUE (nome, curso_id, periodo_letivo_id)
);

CREATE TABLE disciplina (
    id              SERIAL PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL UNIQUE,
    carga_horaria   SMALLINT
);

CREATE TABLE curso_disciplina (
    id              SERIAL PRIMARY KEY,
    curso_id        INTEGER NOT NULL REFERENCES curso(id),
    disciplina_id   INTEGER NOT NULL REFERENCES disciplina(id),
    UNIQUE (curso_id, disciplina_id)
);

CREATE TABLE professor (
    id          SERIAL PRIMARY KEY,
    nome        VARCHAR(150) NOT NULL,
    email       VARCHAR(150) UNIQUE,
    status      VARCHAR(20) NOT NULL DEFAULT 'ativo' CHECK (status IN ('ativo', 'inativo')),
    criado_em   TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE professor_campus (
    professor_id    INTEGER NOT NULL REFERENCES professor(id),
    campus_id       INTEGER NOT NULL REFERENCES campus(id),
    PRIMARY KEY (professor_id, campus_id)
);

CREATE TABLE sala (
    id          SERIAL PRIMARY KEY,
    nome        VARCHAR(50) NOT NULL,
    campus_id   INTEGER NOT NULL REFERENCES campus(id),
    capacidade  SMALLINT,
    tipo        VARCHAR(30),
    UNIQUE (nome, campus_id)
);

CREATE TABLE dia_semana (
    id      SMALLINT PRIMARY KEY,
    nome    VARCHAR(15) NOT NULL UNIQUE
);

INSERT INTO dia_semana (id, nome) VALUES
    (1, 'Domingo'), (2, 'Segunda'), (3, 'Terça'), (4, 'Quarta'),
    (5, 'Quinta'), (6, 'Sexta'), (7, 'Sábado');

-- =========================
-- Aula (núcleo de horários)
-- =========================

CREATE TABLE aula (
    id                  SERIAL PRIMARY KEY,
    turma_id            INTEGER  NOT NULL REFERENCES turma(id),
    disciplina_id       INTEGER  NOT NULL REFERENCES disciplina(id),
    professor_id        INTEGER  NOT NULL REFERENCES professor(id),
    sala_id             INTEGER  NOT NULL REFERENCES sala(id),
    dia_semana_id       SMALLINT NOT NULL REFERENCES dia_semana(id),
    periodo_letivo_id   INTEGER  NOT NULL REFERENCES periodo_letivo(id),
    hora_inicio         TIME NOT NULL,
    hora_fim            TIME NOT NULL,
    CHECK (hora_fim > hora_inicio),

    -- impede duas aulas idênticas no mesmo horário exato (checagem simples)
    UNIQUE (sala_id, dia_semana_id, periodo_letivo_id, hora_inicio),

    -- impede sobreposição real de horários (não só o mesmo hora_inicio),
    -- usando EXCLUDE com faixa de tempo (tsrange sobre hora_inicio/hora_fim)
    EXCLUDE USING gist (
        sala_id WITH =,
        dia_semana_id WITH =,
        periodo_letivo_id WITH =,
        tsrange(
            ('2000-01-01 ' || hora_inicio)::timestamp,
            ('2000-01-01 ' || hora_fim)::timestamp
        ) WITH &&
    ),
    EXCLUDE USING gist (
        professor_id WITH =,
        dia_semana_id WITH =,
        periodo_letivo_id WITH =,
        tsrange(
            ('2000-01-01 ' || hora_inicio)::timestamp,
            ('2000-01-01 ' || hora_fim)::timestamp
        ) WITH &&
    ),
    EXCLUDE USING gist (
        turma_id WITH =,
        dia_semana_id WITH =,
        periodo_letivo_id WITH =,
        tsrange(
            ('2000-01-01 ' || hora_inicio)::timestamp,
            ('2000-01-01 ' || hora_fim)::timestamp
        ) WITH &&
    )
);

CREATE INDEX idx_aula_turma ON aula(turma_id);
CREATE INDEX idx_aula_professor ON aula(professor_id);
CREATE INDEX idx_aula_sala ON aula(sala_id);
CREATE INDEX idx_aula_dia ON aula(dia_semana_id);

-- =========================
-- Administradores
-- =========================

CREATE TABLE administrador (
    id              SERIAL PRIMARY KEY,
    nome            VARCHAR(150) NOT NULL,
    email           VARCHAR(150) NOT NULL UNIQUE,
    senha_hash      VARCHAR(255) NOT NULL,
    tipo            VARCHAR(30) NOT NULL DEFAULT 'geral'
                    CHECK (tipo IN ('geral', 'horarios', 'academico')),
    status          VARCHAR(20) NOT NULL DEFAULT 'ativo' CHECK (status IN ('ativo', 'inativo')),
    criado_em       TIMESTAMP NOT NULL DEFAULT now(),
    atualizado_em   TIMESTAMP
);

-- =========================
-- ChatBot (opcional / Fase 2)
-- =========================

CREATE TABLE conversa_chatbot (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    iniciado_em   TIMESTAMP NOT NULL DEFAULT now(),
    canal         VARCHAR(30)
);

CREATE TABLE mensagem_chatbot (
    id            BIGSERIAL PRIMARY KEY,
    conversa_id   UUID NOT NULL REFERENCES conversa_chatbot(id),
    remetente     VARCHAR(10) NOT NULL CHECK (remetente IN ('usuario', 'ia')),
    conteudo      TEXT NOT NULL,
    fonte_dados   TEXT,
    criado_em     TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE log_integracao_n8n (
    id            BIGSERIAL PRIMARY KEY,
    mensagem_id   BIGINT REFERENCES mensagem_chatbot(id),
    execucao_id   VARCHAR(100),
    status        VARCHAR(20),
    detalhes      JSONB,
    criado_em     TIMESTAMP NOT NULL DEFAULT now()
);
```

**Exemplos de consultas que essa estrutura resolve diretamente:**

```sql
-- Horário completo de uma turma
SELECT ds.nome AS dia, a.hora_inicio, a.hora_fim, d.nome AS disciplina, p.nome AS professor, s.nome AS sala
FROM aula a
JOIN dia_semana ds ON ds.id = a.dia_semana_id
JOIN disciplina d ON d.id = a.disciplina_id
JOIN professor p ON p.id = a.professor_id
JOIN sala s ON s.id = a.sala_id
WHERE a.turma_id = :turma_id
ORDER BY a.dia_semana_id, a.hora_inicio;

-- Aulas de um professor na segunda-feira
SELECT t.nome AS turma, a.hora_inicio, a.hora_fim, d.nome AS disciplina, s.nome AS sala
FROM aula a
JOIN turma t ON t.id = a.turma_id
JOIN disciplina d ON d.id = a.disciplina_id
JOIN sala s ON s.id = a.sala_id
WHERE a.professor_id = :professor_id AND a.dia_semana_id = 2
ORDER BY a.hora_inicio;

-- Quem está na sala X às 08:00
SELECT p.nome AS professor, t.nome AS turma
FROM aula a
JOIN professor p ON p.id = a.professor_id
JOIN turma t ON t.id = a.turma_id
WHERE a.sala_id = :sala_id AND a.dia_semana_id = :dia
  AND :horario BETWEEN a.hora_inicio AND a.hora_fim;
```

---

## G. Justificativas das principais decisões

**Por que separar `curso_disciplina` em vez de FK direta em `disciplina`?**
Uma disciplina como "Banco de Dados" pode ser lecionada em mais de um curso. Se `disciplina` tivesse `curso_id`, seria preciso duplicar a linha da disciplina para cada curso (ferindo a normalização) ou perder a possibilidade de reaproveitamento. A tabela associativa resolve isso mantendo cada disciplina única no sistema.

**Como os horários foram modelados?**
Nenhuma informação de horário é texto solto. `aula` é a tabela central, com FKs para todas as dimensões pedidas no documento (turma, disciplina, professor, sala, dia da semana, período letivo) mais `hora_inicio`/`hora_fim`. As três formas de consulta (turma, professor, sala) não exigem tabelas separadas — são apenas `WHERE` diferentes sobre `aula`, o que evita duplicação de dado.

**Como professores, turmas e salas se relacionam?**
Todos se conectam apenas através de `aula`, nunca diretamente entre si. Isso evita relacionamentos redundantes (ex.: não existe uma FK direta de `turma` para `sala`, porque essa relação só faz sentido no contexto de uma aula específica, em um dia e horário).

**Como evitar conflitos de horário?**
Três mecanismos, em camadas:
1. `CHECK (hora_fim > hora_inicio)` — impede intervalos inválidos.
2. `UNIQUE (sala_id, dia_semana_id, periodo_letivo_id, hora_inicio)` — barreira simples contra duas aulas com o mesmo horário de início na mesma sala.
3. `EXCLUDE USING gist` com `tsrange` — a barreira robusta, que detecta **sobreposição real** de intervalos (não só o mesmo horário de início), aplicada separadamente para sala, professor e turma. Isso cobre os quatro cenários citados no documento: duplo uso de sala, professor em duas aulas simultâneas, turma com duas disciplinas ao mesmo tempo. Ela exige a extensão `btree_gist`, padrão no PostgreSQL.
A aplicação/backend ainda pode (e deve) validar antes de inserir, mas a garantia definitiva fica no banco — assim, nenhum caminho de código consegue burlar a regra.

**Como os administradores são representados?**
Uma única tabela `administrador`, com uma coluna `tipo` (geral / horários / acadêmico) em vez de um sistema de papéis completo. Isso atende ao MVP sem complexidade extra. Se no futuro for necessário granularidade (múltiplos papéis por administrador, permissões por tela), basta criar `papel` e `administrador_papel` (N:N) e aposentar a coluna `tipo` — sem quebrar as tabelas existentes.

**Quais tabelas do ChatBot são realmente necessárias para o MVP?**
Nenhuma é estritamente necessária: o fluxo (usuário → n8n → fontes externas → IA → resposta) pode funcionar 100% sem persistir nada no banco do sistema, já que o n8n e a IA lidam com o processamento no momento da pergunta. `conversa_chatbot`, `mensagem_chatbot` e `log_integracao_n8n` são recomendadas como **Fase 2**, úteis para: histórico de conversas, análise de perguntas mais frequentes, auditoria/depuração de falhas do n8n. Não devem ser criadas "porque sim" no MVP — mas a estrutura acima já está pronta para quando forem necessárias, sem impacto nas tabelas acadêmicas.

**Como a estrutura pode crescer futuramente?**
- Multi-campus: já suportado (`campus`, `professor_campus`, FKs em `curso` e `sala`).
- Múltiplos tipos de administrador com permissões finas: migrar `tipo` para tabela `papel`/`permissao`.
- Turnos/módulos de horário padronizados (ex.: "1º horário", "2º horário" fixos): pode-se adicionar uma tabela `horario_padrao` (com hora_inicio/hora_fim fixos) e trocar `hora_inicio`/`hora_fim` de `aula` por uma FK a ela, se a instituição adotar grade fixa.
- Histórico de alterações: pode-se adicionar tabelas de auditoria (`aula_historico`, etc.) sem alterar o modelo atual.

**O que é MVP e o que é opcional:**
| Necessário para o MVP | Opcional / Fase 2 |
|---|---|
| campus, curso, periodo_letivo, turma, disciplina, curso_disciplina, professor, professor_campus, sala, dia_semana, aula, administrador | conversa_chatbot, mensagem_chatbot, log_integracao_n8n |
