# SGPJ — Infraestrutura Simplificada

Terraform e bootstrap de uma topologia AWS compacta para executar o Frontend, a API Java, o Agent-Backend, MySQL e RabbitMQ. Os recursos descritos aqui são os definidos nesta pasta; a infraestrutura principal do repositório fica fora do escopo.

## O que é provisionado

- VPC com subnets públicas e privadas em pelo menos duas zonas de disponibilidade, Internet Gateway e NAT Gateway.
- Application Load Balancer público; tráfego HTTP é redirecionado para HTTPS quando `acm_certificate_arn` é informado.
- Duas EC2 frontend privadas por padrão, servindo imagens do ECR e encaminhando `/api` e rotas Java para a API privada, e `/agent` para o Agent-Backend.
- Uma EC2 privada com Docker executando a API Java, Agent-Backend, MySQL e RabbitMQ numa rede de containers. Dados de MySQL e RabbitMQ ficam em volumes Docker persistentes no disco da instância.
- ECR para as três imagens; perfis IAM separados para ECR/SSM e leitura do segredo da aplicação apenas pelo backend.
- Observabilidade opcional. Grafana fica restrito ao CIDR de administração configurado; Prometheus e Loki não são expostos à Internet por este Security Group.

## Limites desta topologia

Esta opção simplifica a quantidade de componentes, mas ainda é um único host para API, agente, banco e fila. Portanto, não oferece alta disponibilidade do backend, do MySQL ou do RabbitMQ. Os volumes no disco EC2 não substituem backup externo. Para produção com requisitos de continuidade, adote banco gerenciado/backup testado, armazenamento persistente fora do ciclo de vida da instância, e réplicas independentes dos serviços.

O provedor de IA continua sendo determinado pelo código do Agent-Backend. A infraestrutura apenas injeta as variáveis `LLM_API_KEY` e `LLM_MODEL` a partir do Secrets Manager; para usar um endpoint corporativo diferente do Gemini, é necessário que o Agent-Backend tenha o adaptador correspondente e que o segredo contenha as variáveis exigidas por esse adaptador.

## Pré-requisitos

- Conta AWS com permissões para VPC, EC2, ALB, IAM, ECR, Secrets Manager e SSM.
- AWS CLI autenticada, Terraform 1.1 ou superior, Docker, Node.js/npm, Maven e Java 21.
- Um certificado ACM válido na mesma região do ALB para uso em produção.
- Uma imagem Ubuntu compatível com a região. Confira `ami_id`; o ID de exemplo é específico da região/conta.
- Segredo JSON criado no AWS Secrets Manager, criptografado com a chave gerenciada AWS `aws/secretsmanager` (ou conceda `kms:Decrypt` ao role backend se usar uma chave própria).

## Segredo da aplicação

Crie um segredo JSON e configure apenas o ARN em `app_secrets_arn` no `terraform.tfvars`. Não coloque valores secretos no Terraform, arquivo tfvars, User Data, Git ou imagens.

Exemplo de formato (valores omitidos):

```json
{
  "DB_PASSWORD": "...",
  "JWT_SECRET": "...",
  "RABBITMQ_USERNAME": "...",
  "RABBITMQ_PASSWORD": "...",
  "SPRING_MAIL_HOST": "smtp.corp.example",
  "SPRING_MAIL_PORT": "587",
  "SPRING_MAIL_USERNAME": "...",
  "SPRING_MAIL_PASSWORD": "...",
  "SPRING_MAIL_USERNAME_FROM": "...",
  "CLIENT_ID": "...",
  "CLIENT_SECRET": "...",
  "TENANT_ID": "...",
  "REDIRECT_URI": "https://app.example/login/oauth2/code/azure",
  "FRONTEND_URL": "https://app.example",
  "DATAJUD_API_KEY": "...",
  "CLOUDFLARE_SECRET_KEY": "...",
  "LLM_API_KEY": "...",
  "LLM_MODEL": "..."
}
```

`DB_PASSWORD`, `JWT_SECRET`, RabbitMQ credentials, `LLM_API_KEY` e `LLM_MODEL` são necessários para iniciar os containers da aplicação. SMTP e integrações adicionais exigem os respectivos valores reais. Para IA corporativa que não seja Gemini, adapte primeiro o Agent-Backend e atualize o contrato deste segredo.

## Configurar e implantar

1. Copie `terraform.tfvars.example` para `terraform.tfvars`; configure dois CIDRs de subnet pública, duas zonas disponíveis, `ami_id`, `app_secrets_arn` e `acm_certificate_arn`.
2. Verifique se o certificado corresponde ao domínio público e configure o DNS desse domínio para o DNS do ALB apresentado pelo Terraform.
3. Configure credenciais AWS com menor privilégio. Para operação de instâncias, use SSM Session Manager; não é necessário abrir SSH.
4. Execute o script a partir desta pasta:

```bash
./deploy.sh plan
./deploy.sh deploy
```

`deploy` inicializa e aplica Terraform com confirmação interativa, constrói e publica as três imagens e tenta atualizá-las via SSM. O bootstrap das instâncias novas aguarda a publicação das imagens. Não existe `-auto-approve`.

O caminho dos repositórios Frontend, Backend e Agent-Backend é calculado relativamente a esta pasta. Se os projetos estiverem em outro local, configure `FRONTEND_PATH`, `BACKEND_PATH` e `AGENT_PATH`.

Saídas úteis:

- `application_url`: URL pública do ALB (HTTPS se o certificado foi informado).
- `load_balancer_dns_name`: nome DNS para apontar o domínio.
- `frontend_instance_id` e `backend_instance_id`: instâncias gerenciadas.
- `ecr_*_repository_url`: repositórios das imagens.

Se já existir uma infraestrutura criada com esta pasta, examine o plano com cuidado: os frontends saem das subnets públicas e passam a ficar privados atrás do ALB, o que substitui as instâncias frontend. O backend existente recebe novo User Data sem substituição automática para evitar apagar o banco local, mas o cloud-init não reaplica esse script em uma instância já inicializada. Faça backup/restore verificado do banco e planeje a migração da EC2 backend antes de executar o primeiro deploy atualizado. Não aceite um plano que substitua o backend antes de confirmar a cópia dos dados.

## Acesso e operação

- Administrar EC2 com SSM Session Manager. As regras não aceitam SSH público.
- A instância backend precisa sair pela NAT para ECR, Secrets Manager e provedores externos.
- O role backend lê somente o segredo configurado; os valores não são armazenados no User Data. O estado Terraform continua contendo infraestrutura e referências, então proteja e armazene o estado remotamente com criptografia e controle de acesso antes de uso compartilhado.
- Consultar logs de bootstrap em `/var/log/sgpj-bootstrap.log`; logs dos serviços estão disponíveis em `docker logs` via SSM.
- Antes de atualizar ou substituir a EC2 backend existente, faça backup verificável do MySQL e valide o plano Terraform. O banco atual está co-localizado e a substituição do host pode causar perda dos dados locais.
- Remova `db_password` do `terraform.tfvars` local legado e rotacione a credencial antiga; o runtime novo obtém `DB_PASSWORD` do Secrets Manager.
- Configure alarmes, retenção de logs, backup externo, rotação do segredo e plano de restauração antes de tráfego real.

## Custos e opções desativadas

NAT Gateway, ALB, EC2, ECR e tráfego geram custos. Consulte a calculadora AWS para os tamanhos e região escolhidos; o valor varia por uso e não é estimado aqui. EFS e buckets do data lake/logs permanecem desativados nos arquivos desta pasta e não fazem parte desta arquitetura simplificada.

## Limpeza

Inspecione o plano antes de destruir recursos. Os repositórios ECR têm `prevent_destroy`; imagens e repositórios podem exigir remoção separada. Preserve backups do banco antes de remover a EC2 backend.
