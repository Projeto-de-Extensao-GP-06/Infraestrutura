SET NAMES utf8mb4;
SET CHARACTER SET utf8mb4;
DROP DATABASE IF EXISTS sgpj;
CREATE DATABASE sgpj;
USE sgpj;

-- =========================================================
-- TABELAS DE DOMÍNIO
-- =========================================================

CREATE TABLE status_cliente (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE tipo_documento (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE prioridade (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(50) NOT NULL
);

CREATE TABLE fase_processo (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE sigla_tribunal (
    id INT AUTO_INCREMENT PRIMARY KEY,
    sigla_tribunal VARCHAR(10) NOT NULL UNIQUE
);

CREATE TABLE tipo_alteracao (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(70) NOT NULL UNIQUE
);

CREATE TABLE motivo_status_processo (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL UNIQUE,
    aplicavel_a ENUM('SUSPENSO', 'ENCERRADO', 'AMBOS') NOT NULL
);

CREATE TABLE permissao (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL UNIQUE
);

CREATE TABLE microsoft_token_config (
    id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    refresh_token TEXT NULL,
    data_criacao DATETIME NULL
);

-- =========================================================
-- TABELAS BASE
-- =========================================================

CREATE TABLE endereco (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    cep VARCHAR(10),
    logradouro VARCHAR(150) NOT NULL,
    numero VARCHAR(10) NOT NULL,
    bairro VARCHAR(100) NOT NULL,
    cidade VARCHAR(100) NOT NULL,
    estado CHAR(2) NOT NULL,
    complemento VARCHAR(100)
);

CREATE TABLE padrao_caminho_armazenamento (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    cliente_id BIGINT NOT NULL,
    caminho_base VARCHAR(255) NOT NULL UNIQUE
);

-- =========================================================
-- USUÁRIO E CARGO
-- =========================================================

CREATE TABLE cargo (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(90) NOT NULL UNIQUE,
    criado_por BIGINT,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE usuario (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    senha VARCHAR(255),
    cargo_id INT,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ativo TINYINT NOT NULL DEFAULT 1,
    FOREIGN KEY (cargo_id) REFERENCES cargo(id)
);

CREATE TABLE usuario_refresh_token (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    token VARCHAR(255) NOT NULL UNIQUE,
    usuario_id BIGINT NOT NULL,
    expira_em DATETIME NOT NULL,
    revogado TINYINT NOT NULL DEFAULT 0,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (usuario_id) REFERENCES usuario(id) ON DELETE CASCADE
);

ALTER TABLE cargo
    ADD CONSTRAINT fk_cargo_usuario
        FOREIGN KEY (criado_por) REFERENCES usuario(id);

-- =========================================================
-- CLIENTE
-- =========================================================

CREATE TABLE cliente (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome_razao_social VARCHAR(150) NOT NULL,
    cpf_cnpj VARCHAR(14) UNIQUE,
    is_pf TINYINT NOT NULL,
    rg VARCHAR(15),
    status_cliente_id INT NOT NULL,
    como_conheceu ENUM('INSTAGRAM', 'SITE', 'INDICACAO', 'OUTROS') NOT NULL,
    endereco_id BIGINT,
    data_hora_envio_formulario DATETIME,
    data_hora_transformacao_em_cliente DATETIME,
    FOREIGN KEY (status_cliente_id) REFERENCES status_cliente(id),
    FOREIGN KEY (endereco_id) REFERENCES endereco(id)
);

CREATE TABLE contato (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    email VARCHAR(255) NOT NULL,
    telefone VARCHAR(20) NOT NULL,
    profissao VARCHAR(100),
    cliente_id BIGINT NOT NULL,
    principal TINYINT DEFAULT 0,
    FOREIGN KEY (cliente_id) REFERENCES cliente(id)
);

ALTER TABLE padrao_caminho_armazenamento
    ADD CONSTRAINT fk_padrao_caminho_cliente
        FOREIGN KEY (cliente_id) REFERENCES cliente(id);

-- =========================================================
-- PROCESSO API
-- =========================================================

CREATE TABLE processo_dados_api (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    numero_cnj VARCHAR(25) UNIQUE,
    tribunal_tramitacao VARCHAR(200),
    instancia VARCHAR(200),
    data_ajuizamento DATETIME,
    nivel_sigilo VARCHAR(50),
    classe_processual VARCHAR(255),
    formato VARCHAR(100),
    sistema_tribunal VARCHAR(200),
    orgao_julgador VARCHAR(255),
    assunto VARCHAR(255)
);

CREATE TABLE movimentacoes_oficiais (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(20),
    descricao TEXT,
    data_hora_movimentacao DATETIME,
    processo_dados_api_id BIGINT,
    FOREIGN KEY (processo_dados_api_id) REFERENCES processo_dados_api(id)
);

-- =========================================================
-- DOCUMENTO
-- =========================================================

CREATE TABLE documento (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    criado_por_usuario_id BIGINT NOT NULL,
    tipo_documento_id INT NOT NULL,
    padrao_caminho_armazenamento_id BIGINT,
    nome_original VARCHAR(255) NOT NULL,
    mime_type VARCHAR(100),
    tamanho_bytes BIGINT,
    hash_arquivo CHAR(64),
    onedrive_drive_id VARCHAR(100),
    onedrive_item_id VARCHAR(200),
    onedrive_web_url VARCHAR(1024),
    onedrive_url_thumbnail TEXT,
    onedrive_url_download TEXT,
    data_hora_criacao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ultima_atualizacao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ativo TINYINT DEFAULT 1,
    inativado_em DATETIME,
    inativado_por_usuario_id BIGINT,
    FOREIGN KEY (criado_por_usuario_id) REFERENCES usuario(id),
    FOREIGN KEY (tipo_documento_id) REFERENCES tipo_documento(id),
    FOREIGN KEY (padrao_caminho_armazenamento_id) REFERENCES padrao_caminho_armazenamento(id),
    FOREIGN KEY (inativado_por_usuario_id) REFERENCES usuario(id)
);

-- =========================================================
-- PROCESSO APLICAÇÃO
-- =========================================================

CREATE TABLE processo_dados_aplicacao (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    usuario_responsavel_id BIGINT,
    cliente_id BIGINT NOT NULL,
    parte_contraria VARCHAR(255),
    descricao_caso TEXT,
    observacao TEXT,
    prioridade_id INT,
    fase_processo_id INT,
    ultima_atualizacao DATETIME,
    data_hora_inicio DATETIME,
    status ENUM('ATIVO', 'SUSPENSO', 'ENCERRADO', 'SOLICITACAO', 'NEGADO') NOT NULL DEFAULT 'ATIVO',
    data_audiencia DATETIME,
    encerrado_suspenso_em              DATETIME,
    encerrado_suspenso_por_usuario_id  BIGINT,
    motivo_status_processo_id          INT,
    justificativa_status               TEXT,
    sigla_tribunal_id INT,
    valor_causa DECIMAL(15,2),
    cnpj_informado_formulario VARCHAR(14),
    processo_dados_api_id BIGINT,
    FOREIGN KEY (usuario_responsavel_id)
        REFERENCES usuario(id),
    FOREIGN KEY (cliente_id)
        REFERENCES cliente(id),
    FOREIGN KEY (prioridade_id)
        REFERENCES prioridade(id),
    FOREIGN KEY (fase_processo_id)
        REFERENCES fase_processo(id),
    FOREIGN KEY (encerrado_suspenso_por_usuario_id)
        REFERENCES usuario(id),
    FOREIGN KEY (motivo_status_processo_id)
        REFERENCES motivo_status_processo(id),
    FOREIGN KEY (sigla_tribunal_id)
        REFERENCES sigla_tribunal(id),
    FOREIGN KEY (processo_dados_api_id)
        REFERENCES processo_dados_api(id)
);

CREATE TABLE processo_documento (
    documento_id BIGINT,
    processo_dados_aplicacao_id BIGINT,
    anexado_por_usuario_id BIGINT,
    anexado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (documento_id, processo_dados_aplicacao_id),
    FOREIGN KEY (documento_id) REFERENCES documento(id),
    FOREIGN KEY (processo_dados_aplicacao_id) REFERENCES processo_dados_aplicacao(id),
    FOREIGN KEY (anexado_por_usuario_id) REFERENCES usuario(id)
);

CREATE TABLE historico_processo (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    processo_dados_aplicacao_id BIGINT NOT NULL,
    usuario_id BIGINT NOT NULL,
    descricao_alteracao TEXT,
    data_hora_alteracao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo_alteracao_id INT NOT NULL,
    fase_anterior_id INT,
    fase_nova_id INT,
    FOREIGN KEY (processo_dados_aplicacao_id) REFERENCES processo_dados_aplicacao(id),
    FOREIGN KEY (usuario_id) REFERENCES usuario(id),
    FOREIGN KEY (tipo_alteracao_id) REFERENCES tipo_alteracao(id),
    FOREIGN KEY (fase_anterior_id) REFERENCES fase_processo(id),
    FOREIGN KEY (fase_nova_id) REFERENCES fase_processo(id)
);

CREATE TABLE cargo_permissao (
    cargo_id INT,
    permissao_id INT,
    atribuido_por BIGINT,
    data_hora_atribuicao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (cargo_id, permissao_id),
    FOREIGN KEY (cargo_id) REFERENCES cargo(id),
    FOREIGN KEY (permissao_id) REFERENCES permissao(id),
    FOREIGN KEY (atribuido_por) REFERENCES usuario(id)
);

CREATE TABLE usuario_otp (
    email VARCHAR(255) PRIMARY KEY,
    otp VARCHAR(60) NOT NULL,
    expira_em DATETIME NOT NULL,
    tentativas INT NOT NULL DEFAULT 0,
    usuario_valido TINYINT NOT NULL DEFAULT 0
) ENGINE=MEMORY;

CREATE TABLE shedlock (
    name VARCHAR(64) NOT NULL,
    lock_until TIMESTAMP(3) NOT NULL,
    locked_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    locked_by VARCHAR(255) NOT NULL,
    PRIMARY KEY (name)
);

-- =========================================================
-- ÍNDICES
-- =========================================================
CREATE INDEX idx_usuario_cargo_id ON usuario(cargo_id);
CREATE INDEX idx_usuario_ativo ON usuario(ativo);
CREATE INDEX idx_cliente_status ON cliente(status_cliente_id);
CREATE INDEX idx_cliente_endereco ON cliente(endereco_id);
CREATE INDEX idx_cliente_cpf_cnpj ON cliente(cpf_cnpj);
CREATE INDEX idx_processo_api_numero_cnj ON processo_dados_api(numero_cnj);
CREATE INDEX idx_movimentacao_processo ON movimentacoes_oficiais(processo_dados_api_id);
CREATE INDEX idx_processo_app_usuario ON processo_dados_aplicacao(usuario_responsavel_id);
CREATE INDEX idx_processo_app_cliente ON processo_dados_aplicacao(cliente_id);
CREATE INDEX idx_processo_app_fase ON processo_dados_aplicacao(fase_processo_id);
CREATE INDEX idx_processo_app_api ON processo_dados_aplicacao(processo_dados_api_id);
CREATE INDEX idx_processo_app_status ON processo_dados_aplicacao(status);

-- =========================================================
-- INSERTS: DOMÍNIOS E BASE
-- =========================================================

INSERT INTO cargo (id, nome) VALUES (1, 'ADMIN'), (2, 'Sem Cargo');

INSERT INTO usuario (id, nome, email, senha, cargo_id) VALUES 
  (1, 'SISTEMA SGPJ', 'sistema.sgpj@gmail.com', NULL, 1),
  (2, 'Thauany Bezerra', 'thauany@gmail.com', '$2a$12$AD1HxQJj.U.dQaam6fntBOCko5p6vrk/6bLLsv79EgpqzqFt7I5D6', 1);

INSERT INTO permissao (id, nome) VALUES
  (1, 'CRIAR PROCESSO'),
  (2, 'EDITAR PROCESSO'),
  (3, 'EXCLUIR PROCESSO'),
  (4, 'ACEITAR SOLICITAÇÃO'),
  (5, 'NEGAR SOLICITAÇÃO'),
  (6, 'CRIAR CLIENTE'),
  (7, 'EDITAR CLIENTE'),
  (8, 'EXCLUIR CLIENTE'),
  (9, 'CRIAR CARGO'),
  (10, 'EDITAR CARGO'),
  (11, 'EXCLUIR CARGO'),
  (12, 'CRIAR USUÁRIO'),
  (13, 'EDITAR USUÁRIO'),
  (14, 'EXCLUIR USUÁRIO'),
  (15, 'CRIAR DOCUMENTO'),
  (16, 'EDITAR DOCUMENTO'),
  (17, 'EXCLUIR DOCUMENTO'),
  (18, 'TODAS AS PERMISSÕES'),
  (19, 'SEM PERMISSÕES');

INSERT INTO cargo_permissao (cargo_id, permissao_id) VALUES (1, 18), (2, 19);

INSERT INTO status_cliente (id, nome) VALUES (1, 'LEAD'), (2, 'INATIVO'), (3, 'ATIVO');

INSERT INTO fase_processo (id, nome) VALUES
  (1, 'INICIAL'),
  (2, 'EMENDA A INCIAL'),
  (3, 'CITAÇÃO'),
  (4, 'DEFESA'),
  (5, 'SANEAMENTO'),
  (6, 'JULGAMENTO'),
  (7, 'SENTENÇA'),
  (8, 'CUPRIMENTO DE SENTENÇA'),
  (9, 'PENHORA'),
  (10, 'ACORDO'),
  (11, 'SUSPENSO'),
  (12, 'AUDIÊNCIA');

INSERT INTO sigla_tribunal (id, sigla_tribunal) VALUES
  (1, 'TJAC'), (2, 'TJAL'), (3, 'TJAP'), (4, 'TJAM'), (5, 'TJBA'),
  (6, 'TJCE'), (7, 'TJDF'), (8, 'TJES'), (9, 'TJGO'), (10, 'TJMA'),
  (11, 'TJMT'), (12, 'TJMS'), (13, 'TJMG'), (14, 'TJPA'), (15, 'TJPB'),
  (16, 'TJPR'), (17, 'TJPE'), (18, 'TJPI'), (19, 'TJRJ'), (20, 'TJRN'),
  (21, 'TJRS'), (22, 'TJRO'), (23, 'TJRR'), (24, 'TJSC'), (25, 'TJSE'),
  (26, 'TJSP'), (27, 'TJTO'), (28, 'TRT2');

INSERT INTO prioridade (id, nome) VALUES (1, 'ALTA'), (2, 'MEDIA'), (3, 'BAIXA');

INSERT INTO tipo_documento (id, nome) VALUES
  (1, 'RG'),
  (2, 'DOCUMENTO DE DEFESA'),
  (3, 'COMPROVANTE DE ENDEREÇO'),
  (4, 'CTPS'),
  (5, 'PROCURAÇÃO'),
  (6, 'OUTROS');

INSERT INTO tipo_alteracao (id, nome) VALUES
  (1, 'ABERTURA DE PROCESSO'),
  (2, 'FECHAMENTO DE PROCESSO'),
  (3, 'MUDANÇA DE STATUS'),
  (4, 'ADIÇÃO DE DOCUMENTO'),
  (5, 'ADIÇÃO DE ARQUIVO'),
  (6, 'OBSERVAÇÃO'),
  (7, 'ATUALIZAÇÃO DE DADOS'),
  (8, 'ALTERAÇÃO DE RESPONSÁVEL'),
  (9, 'AUDIÊNCIA');

INSERT INTO motivo_status_processo (id, nome, aplicavel_a) VALUES
  (1, 'ACORDO', 'ENCERRADO'),
  (2, 'SEM RESOLUÇÃO DO MÉRITO', 'ENCERRADO'),
  (3, 'PENHORA TOTAL', 'ENCERRADO'),
  (4, 'PAGAMENTO VOLUNTÁRIO', 'ENCERRADO'),
  (5, 'ACORDO PARCELADO', 'SUSPENSO'),
  (6, 'TRATATIVAS', 'SUSPENSO'),
  (7, 'AUSÊNCIA DE BENS', 'SUSPENSO'),
  (8, 'DETERMINAÇÃO JUDICIAL', 'SUSPENSO'),
  (9, 'OUTROS', 'AMBOS');

INSERT INTO cliente (id, nome_razao_social, cpf_cnpj, is_pf, status_cliente_id, como_conheceu, data_hora_transformacao_em_cliente) VALUES
  (1, 'Maria Fernanda Souza',    '98765432100',    1, 3, 'INDICACAO', NOW()),
  (2, 'Construtora Omega LTDA',  '12345678000195', 0, 3, 'SITE',      NOW()),
  (3, 'Pedro Augusto Lima',      '11122233344',    1, 3, 'INDICACAO', NOW()),
  (4, 'Tech Solutions S/A',      '98765432000111', 0, 3, 'OUTROS',    NOW()),
  (5, 'Ana Paula Rodrigues',     '55566677788',    1, 3, 'INSTAGRAM', NOW()),
  (6, 'Logística Rápida ME',     '11223344000155', 0, 3, 'SITE',      NOW()),
  (7, 'Carlos Eduardo Martins',  '33344455566',    1, 3, 'INDICACAO', NOW()),
  (8, 'Indústria Nova LTDA',     '22334455000177', 0, 3, 'OUTROS',    NOW()),
  (9, 'Beatriz Santos Ferreira', '77788899900',    1, 3, 'INSTAGRAM', NOW()),
  (10, 'Roberto Carvalho Nunes', '44455566677',    1, 3, 'INDICACAO', NOW());

-- =========================================================
-- 1. PROCESSO_DADOS_API (30 REGISTROS REAIS DO EXCEL/CSV)
-- =========================================================
INSERT INTO processo_dados_api (id, numero_cnj, tribunal_tramitacao, instancia, data_ajuizamento, nivel_sigilo, classe_processual, formato, sistema_tribunal, orgao_julgador, assunto) VALUES
  (1,  '10019948320245020047', 'TRT2 - Tribunal Regional do Trabalho 2ª Região', '1ª Instância', '2024-11-04 09:30:00', 'Público', 'Ação Trabalhista - Rito Ordinário',     'Eletrônico', 'PJe',    '47ª Vara do Trabalho de São Paulo',       'Rescisão Contratual / Verbas Rescisórias'),
  (2,  '00505377820248160182', 'TJPR - Tribunal de Justiça do Paraná',            '1ª Instância', '2024-12-04 14:15:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'Projudi', 'Juizado Especial Cível de Curitiba',       'Cédula de Crédito Bancário - Inadimplemento'),
  (3,  '10058454320248260361', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-01-03 10:20:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '2ª Vara Cível da Comarca de Mogi das Cruzes', 'Inadimplemento Contratual / Duplicatas'),
  (4,  '00206821220258260224', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2025-04-15 11:00:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '5ª Vara Cível da Comarca de Guarulhos',    'Financiamento Veicular / Alienação Fiduciária'),
  (5,  '10026174920248260009', 'TJSP - Tribunal de Justiça de São Paulo',         '2ª Instância', '2024-12-14 16:45:00', 'Público', 'Agravo de Instrumento Cível',           'Eletrônico', 'ESAJ',   '18ª Câmara de Direito Privado - TJSP',     'Cobrança Empresarial B2B / Bloqueio'),
  (6,  '10065578520258260009', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2025-02-03 13:30:00', 'Público', 'Ação Monitória',                         'Eletrônico', 'ESAJ',   '1ª Vara Cível do Foro Regional da Vila Prudente', 'Cobrança de Serviços Prestados'),
  (7,  '00034933320248260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-01-24 15:10:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '3ª Vara Cível do Foro Regional de São Miguel Paulista', 'Cobrança Bancária / Penhora Veicular'),
  (8,  '10122120220228260152', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2022-02-18 09:00:00', 'Público', 'Ação Monitória',                         'Eletrônico', 'ESAJ',   '1ª Vara Cível da Comarca de Cotia',        'Cobrança Comercial B2B'),
  (9,  '10004841120258260361', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2025-01-22 14:00:00', 'Público', 'Ação Monitória',                         'Eletrônico', 'ESAJ',   '1ª Vara Cível da Comarca de Mogi das Cruzes', 'Recuperação de Crédito Industrial'),
  (10, '10068133120248260278', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-02-13 11:20:00', 'Público', 'Ação Monitória',                         'Eletrônico', 'ESAJ',   '2ª Vara Cível da Comarca de Itaquaquecetuba', 'Execução Patrimonial / SNIPER'),
  (11, '10056052220208260126', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2020-04-22 16:30:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '3ª Vara Cível da Comarca de Caraguatatuba', 'Avaliação e Penhora de Bens Industriais'),
  (12, '00052567920258260152', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2025-09-24 10:15:00', 'Público', 'Cumprimento de Sentença',                'Eletrônico', 'ESAJ',   '2ª Vara Cível da Comarca de Cotia',        'Recuperação de Crédito Bancário PJ'),
  (13, '10242356220248260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-11-11 13:40:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '2ª Vara Cível do Foro Regional de São Miguel Paulista', 'Crédito Consignado em Atraso'),
  (14, '10154147720218260004', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2021-06-13 15:50:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '1ª Vara Cível do Foro Regional da Lapa',    'Cobrança B2B / Restrição RENAJUD'),
  (15, '10211861220248260361', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-04-21 09:15:00', 'Público', 'Procedimento Comum Cível',               'Eletrônico', 'ESAJ',   '3ª Vara Cível da Comarca de Mogi das Cruzes', 'Cobrança de Mensalidades Escolares'),
  (16, '10148843620228260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2022-04-24 14:30:00', 'Público', 'Busca e Apreensão em Alienação Fiduciária', 'Eletrônico', 'ESAJ', '4ª Vara Cível do Foro Regional de São Miguel Paulista', 'Inadimplemento Contratual Fiduciário'),
  (17, '10328588020228260007', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2022-10-13 10:50:00', 'Público', 'Procedimento Comum Cível',               'Eletrônico', 'ESAJ',   '1ª Vara Cível do Foro Regional de Itaquera', 'Cobrança Comercial Atacadista'),
  (18, '00030894220258260006', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2025-01-28 11:45:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '2ª Vara Cível do Foro Regional da Penha de França', 'Bloqueio de Ativos SISBAJUD'),
  (19, '10053570920218260292', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2021-10-03 16:10:00', 'Público', 'Procedimento Comum Cível',               'Eletrônico', 'ESAJ',   '1ª Vara Cível da Comarca de Jacareí',      'Recuperação de Crédito Bancário PJ'),
  (20, '00034881120248260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-11-24 13:20:00', 'Público', 'Ação Monitória',                         'Eletrônico', 'ESAJ',   '1ª Vara Cível do Foro Regional de São Miguel Paulista', 'Embargos à Monitória em Análise'),
  (21, '10182161120228260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2022-02-10 15:30:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '2ª Vara Cível do Foro Regional de São Miguel Paulista', 'Crédito Recuperado via Acordo'),
  (22, '10025277520238260009', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2023-09-25 10:00:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '3ª Vara Cível do Foro Regional da Vila Prudente', 'Execução de Contratos e Duplicatas'),
  (23, '10119377020178260009', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2017-11-17 14:10:00', 'Público', 'Procedimento Comum Cível',               'Eletrônico', 'ESAJ',   '2ª Vara Cível do Foro Regional da Vila Prudente', 'Empréstimo Pessoal Inadimplido'),
  (24, '00017707620248260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-09-25 11:15:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '4ª Vara Cível do Foro Regional de São Miguel Paulista', 'Cédula de Crédito Bancário PF'),
  (25, '10030205420248260191', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2024-01-04 16:25:00', 'Público', 'Busca e Apreensão em Alienação Fiduciária', 'Eletrônico', 'ESAJ', '1ª Vara da Comarca de Ferraz de Vasconcelos', 'Busca de Veículo Financiado'),
  (26, '10061015020258260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2025-10-03 09:40:00', 'Público', 'Procedimento Comum Cível',               'Eletrônico', 'ESAJ',   '3ª Vara Cível do Foro Regional de São Miguel Paulista', 'Arresto Cautelar de Ativos PJ'),
  (27, '10012783520228260006', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2022-03-22 15:00:00', 'Público', 'Procedimento Comum Cível',               'Eletrônico', 'ESAJ',   '1ª Vara Cível do Foro Regional da Penha de França', 'Cobrança de Honorários Educacionais'),
  (28, '10012324820245020603', 'TRT2 - Tribunal Regional do Trabalho 2ª Região', '1ª Instância', '2024-04-18 10:30:00', 'Público', 'Ação Trabalhista - Rito Ordinário',     'Eletrônico', 'PJe',    '3ª Vara do Trabalho da Zona Leste (São Paulo)', 'Desconsideração de PJ / Inclusão de Sócios'),
  (29, '10001002020238260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2023-11-21 14:50:00', 'Público', 'Procedimento Comum Cível',               'Eletrônico', 'ESAJ',   '1ª Vara Cível do Foro Regional de São Miguel Paulista', 'Recuperação de Crédito Homologada'),
  (30, '10186445620238260005', 'TJSP - Tribunal de Justiça de São Paulo',         '1ª Instância', '2023-02-11 11:10:00', 'Público', 'Execução de Título Extrajudicial',      'Eletrônico', 'ESAJ',   '2ª Vara Cível do Foro Regional de São Miguel Paulista', 'Extinção por Pagamento Integral');
-- =========================================================
-- 2. PROCESSO_DADOS_APLICAÇÃO (30 PROCESSOS VINCULADOS À API)
-- =========================================================
INSERT INTO processo_dados_aplicacao (
  id, usuario_responsavel_id, cliente_id, descricao_caso, observacao,
  prioridade_id, fase_processo_id, ultima_atualizacao, data_hora_inicio,
  status, data_audiencia, encerrado_suspenso_em, encerrado_suspenso_por_usuario_id,
  motivo_status_processo_id, justificativa_status, sigla_tribunal_id,
  valor_causa, cnpj_informado_formulario, processo_dados_api_id
) VALUES
  (1,  2, 2,  'Ação Monitória PJ cobrando inadimplemento de fornecimento fabril.', 'Aguardando publicação de acórdão pelo TRT2.', 1, 6, '2025-06-01 10:00:00', '2024-11-04 09:30:00', 'ATIVO', '2025-09-15 14:00:00', NULL, NULL, NULL, NULL, 28, 151527.96, '12345678000195', 1),
  (2,  2, 1,  'Execução de Cédula de Crédito Bancário (CCB) com garantia pessoal.', 'Tentativa de citação via mandado cumprida com sucesso.', 2, 3, '2025-06-02 11:30:00', '2024-12-04 14:15:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 16, 46129.72, NULL, 2),
  (3,  2, 4,  'Execução de Título Extrajudicial com base em duplicatas protestadas.', 'Aguardando manifestação do executado.', 1, 3, '2025-06-03 09:15:00', '2024-01-03 10:20:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 289141.60, '98765432000111', 3),
  (4,  2, 3,  'Cobrança e execução de financiamento veicular inadimplido.', 'Solicitada penhora online via SISBAJUD de contas do devedor.', 1, 9, '2025-06-04 14:20:00', '2025-04-15 11:00:00', 'ATIVO', '2025-08-20 10:30:00', NULL, NULL, NULL, NULL, 26, 57995.92, NULL, 4),
  (5,  2, 6,  'Cobrança empresarial B2B referente a contratos de transporte logístico.', 'Interposto agravo contra decisão que indeferiu tutela.', 2, 6, '2025-06-05 16:00:00', '2024-12-14 16:45:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 138661.49, '11223344000155', 5),
  (6,  2, 8,  'Ação Monitória para cobrança de títulos e faturas inadimplidas.', 'Julgamento procedente em 1ª instância. Aguardando trânsito.', 1, 6, '2025-06-06 13:40:00', '2025-02-03 13:30:00', 'ATIVO', '2025-07-25 15:00:00', NULL, NULL, NULL, NULL, 26, 413660.05, '22334455000177', 6),
  (7,  2, 5,  'Execução de CCB inadimplida contra devedor pessoa física.', 'Expedido ofício ao DETRAN para bloqueio de transferência veicular.', 3, 9, '2025-06-07 15:10:00', '2024-01-24 15:10:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 73104.66, NULL, 7),
  (8,  2, 2,  'Ação Monitória com celebração de transação consensual.', 'Acordo judicial homologado com quitação integral pelo devedor.', 2, 10, '2025-06-08 17:00:00', '2022-02-18 09:00:00', 'ENCERRADO', NULL, '2025-06-08 17:00:00', 2, 1, 'Homologado acordo judicial e quitação integral da dívida.', 26, 296148.18, '12345678000195', 8),
  (9,  2, 4,  'Recuperação de crédito empresarial de grande porte via composição.', 'Termo de conciliação assinado com depósito voluntário em conta judicial.', 1, 10, '2025-06-09 11:20:00', '2025-01-22 14:00:00', 'ENCERRADO', NULL, '2025-06-09 11:20:00', 2, 1, 'Composição amigável e satisfação integral do crédito exequendo.', 26, 473571.36, '98765432000111', 9),
  (10, 2, 6,  'Ação Monitória em fase executiva contra devedores contumazes.', 'Pesquisas SNIPER e PREVJUD deferidas pelo juízo.', 1, 9, '2025-06-10 10:45:00', '2024-02-13 11:20:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 115754.53, '11223344000155', 10),
  (11, 2, 8,  'Execução de Duplicatas Mercantis com penhora de maquinário.', 'Avaliação pericial de equipamentos industriais juntada aos autos.', 2, 9, '2025-06-11 14:00:00', '2020-04-22 16:30:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 309971.99, '22334455000177', 11),
  (12, 2, 2,  'Cumprimento de sentença de crédito bancário corporativo.', 'Laudo de avaliação patrimonial homologado para leilão judicial.', 1, 9, '2025-06-12 16:20:00', '2025-09-24 10:15:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 210063.12, '12345678000195', 12),
  (13, 2, 7,  'Cobrança de Cédula de Crédito Bancário consignado.', 'Carta de citação expedida com AR digital.', 3, 3, '2025-06-13 09:30:00', '2024-11-11 13:40:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 20647.89, NULL, 13),
  (14, 2, 4,  'Execução empresarial B2B contra grupo de serviços.', 'Restrição de circulação cadastrada no sistema RENAJUD.', 1, 9, '2025-06-14 11:50:00', '2021-06-13 15:50:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 442214.21, '98765432000111', 14),
  (15, 2, 9,  'Ação de cobrança de mensalidades e honorários em atraso.', 'Aguardando retorno do mandado de citação pessoal.', 3, 3, '2025-06-15 15:00:00', '2024-04-21 09:15:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 14572.45, NULL, 15),
  (16, 2, 10, 'Busca e Apreensão decorrente de financiamento automotivo.', 'Frustrada citação presencial; deferida citação por edital.', 2, 3, '2025-06-16 10:15:00', '2022-04-24 14:30:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 57164.47, NULL, 16),
  (17, 2, 6,  'Cobrança atacadista de suprimentos corporativos com acordo.', 'Quitadas todas as parcelas do termo de transação extrajudicial.', 2, 10, '2025-06-17 14:10:00', '2022-10-13 10:50:00', 'ENCERRADO', NULL, '2025-06-17 14:10:00', 2, 1, 'Cumprimento voluntário de termo de composição amigável.', 26, 266643.94, '11223344000155', 17),
  (18, 2, 8,  'Execução por inadimplemento em contratos de engenharia civil.', 'Bloqueio SISBAJUD positivo de valores em conta bancária.', 1, 9, '2025-06-18 16:45:00', '2025-01-28 11:45:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 389554.52, '22334455000177', 18),
  (19, 2, 2,  'Recuperação de crédito bancário de grande porte PJ.', 'Citação deferida com prazo para apresentação de embargos.', 2, 3, '2025-06-19 13:00:00', '2021-10-03 16:10:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 275164.74, '12345678000195', 19),
  (20, 2, 4,  'Ação Monitória com oposição de embargos declaratórios.', 'Conclusos os autos para decisão dos embargos pelo magistrado.', 1, 6, '2025-06-20 15:30:00', '2024-11-24 13:20:00', 'ATIVO', '2025-08-10 14:30:00', NULL, NULL, NULL, NULL, 26, 379340.45, '98765432000111', 20),
  (21, 2, 6,  'Recuperação de mútuo bancário de empresa de logística.', 'Acordo celebrado com plano de recuperação parcelado quitado.', 2, 10, '2025-06-21 11:00:00', '2022-02-10 15:30:00', 'ENCERRADO', NULL, '2025-06-21 11:00:00', 2, 1, 'Satisfação do crédito mediante quitação de acordo pactuado.', 26, 46411.71, '11223344000155', 21),
  (22, 2, 8,  'Execução de títulos extrajudiciais contra terceirizada.', 'Expedido mandado de citação e penhora na sede da empresa.', 1, 3, '2025-06-22 09:20:00', '2023-09-25 10:00:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 423675.58, '22334455000177', 22),
  (23, 2, 1,  'Cobrança de empréstimo consignado inadimplido por correntista.', 'Citação válida realizada; réu não constituiu advogado.', 3, 3, '2025-06-23 16:00:00', '2017-11-17 14:10:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 30860.93, NULL, 23),
  (24, 2, 3,  'Execução de Cédula de Crédito Bancário sem garantias reais.', 'Tentativa de citação no endereço profissional do devedor.', 2, 3, '2025-06-24 10:50:00', '2024-09-25 11:15:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 46725.59, NULL, 24),
  (25, 2, 5,  'Ação de Busca e Apreensão de veículo utilitário financiado.', 'Audiência conciliatória agendada com a financeira.', 2, 6, '2025-06-25 14:30:00', '2024-01-04 16:25:00', 'ATIVO', '2025-09-08 11:00:00', NULL, NULL, NULL, NULL, 26, 21381.39, NULL, 25),
  (26, 2, 2,  'Ação cautelar de arresto de bens de indústria em crise.', 'Deferida ordem liminar de arresto cautelar de maquinário e estoque.', 1, 9, '2025-06-26 15:40:00', '2025-10-03 09:40:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 399970.12, '12345678000195', 26),
  (27, 2, 7,  'Cobrança de contrato educacional de pós-graduação.', 'Citação postal positiva; aguardando prazo de contestação.', 3, 3, '2025-06-27 11:15:00', '2022-03-22 15:00:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 26, 23186.49, NULL, 27),
  (28, 2, 9,  'Execução trabalhista com redirecionamento patrimonial aos sócios.', 'Reconhecido grupo econômico com inclusão dos sócios no polo passivo.', 1, 9, '2025-06-28 14:00:00', '2024-04-18 10:30:00', 'ATIVO', NULL, NULL, NULL, NULL, NULL, 28, 54762.90, NULL, 28),
  (29, 2, 4,  'Recuperação de crédito bancário empresarial de médio porte.', 'Extinção processual com base no art. 924, II do CPC por quitação.', 2, 10, '2025-06-29 16:30:00', '2023-11-21 14:50:00', 'ENCERRADO', NULL, '2025-06-29 16:30:00', 2, 4, 'Pagamento voluntário integral demonstrado nos autos.', 26, 97636.83, '98765432000111', 29),
  (30, 2, 6,  'Execução de duplicatas mercantis e transporte rodoviário.', 'Processo extinto em virtude de quitação integral via alvará.', 1, 7, '2025-06-30 11:30:00', '2023-02-11 11:10:00', 'ENCERRADO', NULL, '2025-06-30 11:30:00', 2, 3, 'Extinção da fase executiva em virtude de satisfação total do débito.', 26, 300971.45, '11223344000155', 30);

-- =========================================================
-- CONFIGURAÇÃO E PERMISSÕES DE ACESSO
-- =========================================================

INSERT INTO microsoft_token_config (refresh_token)
VALUES ('M.C534_BAY.0.U.-Cl8qkU0yAnKgN9ume1Oa32br06eN8h6MuC6zgquEpDXcFiVp9w6df69A4y2uDm07WuC0B0eqo!j9CQxp0nf8rUMFoYlTsyXBlKUsrlN093ce9iJgMjM7!wzaEAfp4FNW5rahu0*dkMe5ybaxeZbAtSfTVS5J!BEclKY37GXC0TJk38B52VcCgP!MvchDJx27vfaJy*pigBryrBzT13mG!o71z9alxqYy*boGc1*aELl4zft1rmO6d5fdFgsm4r5a*OMU42hXVF707G77mqScmAHYTr0oS5oDg4I1Lf8h7LCbNs5ZUf!ClyxIHPCiWvn6mbxE2wknchWZOoLp4mFoXgqlBLLJSt8Tz*9msq1HB6!fAbdDIZTYByA*9J!6soIRfiC0ZtZxAR347m!RXoinluiZWAdejXjao6aReGLcqbZR');

CREATE USER IF NOT EXISTS 'app_sgpj'@'%' IDENTIFIED BY '1234';
GRANT SELECT, INSERT, UPDATE, DELETE ON sgpj.* TO 'app_sgpj'@'%';
FLUSH PRIVILEGES;