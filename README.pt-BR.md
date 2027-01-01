# Keel

**Uma quilha para apps Flutter**: uma arquitetura modular opinativa, uma CLI que a
gera e playbooks que ensinam assistentes de IA a segui-la.

[English](README.md)

## Por que "Keel"

Keel é a quilha: a peça estrutural que corre pelo fundo do casco de um navio. Ela
dá estabilidade e mantém o rumo enquanto vento, ondas e carga mudam. É esse o
papel da arquitetura em um app: a espinha dorsal que mantém o projeto estável e
na mesma direção conforme o time e o código crescem.

## O que é

Começar bem um app Flutter exige tomar as mesmas decisões toda vez: como dividir
pacotes, onde fica o estado, como cada tela recebe suas dependências, como
organizar navegação, rede, analytics e feature flags, e como manter tudo isso
consistente conforme o time e o código crescem. O Keel empacota essas decisões
para você começar de uma estrutura que funciona e já vem testada, e para que
pessoas e assistentes de IA continuem seguindo o mesmo padrão.

São três partes:

1. **Um template de workspace.** `keel init` cria um workspace Dart (pub
   workspace, gerenciado com Melos) com um app e os módulos core que todo app
   precisa.
2. **Geradores.** `keel feature`, `keel core` e `keel component` criam os
   arquivos, registram o pacote no workspace e ligam ao app, com inserção em
   ordem alfabética para os diffs ficarem pequenos. `keel doctor` verifica se as
   convenções continuam valendo.
3. **Playbooks para ferramentas de IA.** Skills e regras escritas uma vez no
   formato aberto Agent Skills (`SKILL.md`) e instaladas no layout que cada
   ferramenta lê: Kiro, Claude Code, GitHub Copilot, Cursor, Codex e qualquer
   uma que leia `AGENTS.md`.

### O código é do seu projeto

O Keel **não é uma biblioteca nem uma dependência**. Nada no seu app importa do
Keel, e o Keel nunca aparece no seu `pubspec.yaml`. A CLI gera os módulos
(`common`, `navigation`, `analytics`, ...) como pacotes comuns dentro do seu
workspace, e a partir daí eles são seus: altere, renomeie ou apague o que quiser.
As diretrizes em `ai/` descrevem o que cada módulo deve oferecer, então você ou
seu assistente de IA também podem escrever a sua própria versão sem usar os
geradores. Atualizar o Keel nunca muda o seu código; leia o
[CHANGELOG](CHANGELOG.md) e aplique o que quiser.

### Independência de fornecedor

Analytics, logs e feature flags são **contratos, não SDKs**. Os módulos
`analytics`, `observability` e `feature_flags` definem uma interface de provider
e trazem uma implementação no-op e uma de debug. Seu app implementa a interface
com o SDK que escolher (Firebase, Sentry, Datadog, LaunchDarkly, ...) e registra
em um único arquivo. As features só conversam com o contrato, então trocar de
fornecedor nunca mexe em uma feature. Veja
[docs/plugging-providers.md](docs/plugging-providers.md) (em inglês).

### Stack e arquitetura

Clean Architecture adaptada a módulos de feature. `flutter_bloc` (Cubit),
`get_it` (um escopo de DI por tela), `go_router`, `dio` com `retrofit` e
`freezed`. As regras estão em [`ai/rules/architecture.md`](ai/rules/architecture.md)
e [`ai/rules/code-style.md`](ai/rules/code-style.md): é o mesmo texto que as
ferramentas de IA recebem.

## Instalação

Requer Dart 3.12+ e Flutter 3.44+ (o projeto gerado usa essas versões), no
Windows, macOS ou Linux. Testado por último com o Flutter 3.50.0, no Windows.

```bash
dart pub global activate --source git https://github.com/keel-foundry/keel-flutter
keel --version
```

Confirme que o diretório `bin` do cache do pub (`~/.pub-cache/bin`) está no
`PATH`. Para rodar direto do código-fonte: `dart run bin/keel.dart <comando>`.

## Começo rápido

```bash
keel init meu_app --org com.acme --ai kiro,claude --ci
cd meu_app
keel feature pedidos --context vendas --with-tests
dart run melos generate          # freezed, json_serializable, retrofit
dart run melos analyze
dart run melos test
cd meu_app && flutter run
```

O `keel init` roda `flutter create` para gerar as pastas Android e iOS e depois
`flutter pub get`. Com FVM, use `--flutter "fvm flutter"`. O endereço da API vem
de `--dart-define=API_BASE_URL=https://api.exemplo.com`.

## Comandos

| Comando | O que faz |
| --- | --- |
| `keel init <nome_do_app>` | Novo workspace. Opções: `--org`, `--module-path`, `--ds-prefix`, `--ai`, `--ci`, `--no-samples`, `--no-platforms`, `--no-pub-get`, `--flutter`. |
| `keel feature <nome>` | Pacote de feature com camadas data, domain, presentation e DI, a rota, o tracking da tela e a ligação com o app. `--context`, `--business-context`, `--local-source`, `--with-tests`, `--no-app-wiring`. |
| `keel core <nome>` | Módulo sem telas. |
| `keel component <Nome> --layer atoms\|molecules\|organisms` | Componente do design system, export no barrel, teste de widget e a story dele no storybook. |
| `keel doctor` | Verifica a lista do workspace, a ligação com o app e a regra de imports entre features. Sai com código 1 se achar problemas. |
| `keel ai install\|update\|list` | Instala as skills e regras para suas ferramentas de IA. |
| `keel ci` | Instala os workflows do GitHub Actions e a PR policy em `.github/`. |

## O que o `keel init` cria

```
meu_app/                     raiz do workspace
├── keel.yaml                configuração do projeto
├── pubspec.yaml             membros do workspace e restrições de versão
├── meu_app/                 o app: router e CoreAppModule (aqui se plugam os fornecedores)
└── module/
    ├── core/
    │   ├── common/          Result, runCatching, FeatureModule, FeatureProvider, SessionCache
    │   ├── navigation/      AppRoute, FeatureNavigation, GoRouteWithArgs, NavigationGraph
    │   ├── network/         NetworkClient (Dio) e re-exports de Retrofit e JSON
    │   ├── design_system/   tokens e componentes
    │   ├── analytics/       eventos, trackers por escopo, contrato AnalyticsProvider
    │   ├── observability/   logs, loggers por escopo, contrato ObservabilityProvider
    │   ├── tracking/        compõe analytics e observability para uma tela
    │   └── feature_flags/   catálogo tipado de flags, FeatureFlags, contrato FlagsProvider
    └── feature/
        └── vendas/pedidos/  um pacote por feature
└── sample/
    ├── meu_app_design_system_sample_app/   storybook: catálogo dos componentes do design system
    └── meu_app_screens_sample_app/         placeholder para um catálogo das telas do app
```

Cada projeto fica com a sua própria cópia dos sample apps. São ferramentas de
desenvolvimento: dependem do design system e nada depende deles.

Uma feature gerada (`keel feature pedidos`) contém:

```
lib/
├── core/navigation/pedidos_navigation.dart      as rotas
└── screen/pedidos/
    ├── data/       response, mapper, service (Retrofit), implementação do repository
    ├── domain/     model, contrato do repository
    ├── presentation/  page, view model (Cubit), state (freezed)
    └── di/         FeatureModule: dependências e tracking da tela
```

## Configuração

Um único arquivo, `keel.yaml`, na raiz do workspace:

```yaml
keel: 0.1.0
app: meu_app         # diretório e nome do pacote do app principal
org: com.acme
module_path: module  # contém core/ e feature/
ds_prefix: Ds        # prefixo das classes do design system (DsButton)
ai_tools: [kiro, claude]
```

Nenhum gerador usa um nome de app fixo: todos leem do arquivo.

## Ferramentas de IA

```bash
keel ai install --tools kiro,claude,copilot,cursor,agents
keel ai update           # depois de atualizar o Keel
```

| Ferramenta | Skills | Regras |
| --- | --- | --- |
| `agents` (Codex e qualquer leitor de `AGENTS.md`) | `.agents/skills/` | `AGENTS.md` |
| `kiro` | `.kiro/skills/` | `.kiro/steering/keel-*.md` |
| `claude` | `.claude/skills/` | `CLAUDE.md` |
| `copilot` | `.agents/skills/` | `.github/copilot-instructions.md` |
| `cursor` | `.agents/skills/` | `.cursor/rules/keel-*.mdc` |

Os arquivos de instruções só são atualizados entre os marcadores `keel:begin` e
`keel:end`, então o seu texto permanece. Skills e regras são rastreadas em
`.keel/manifest.json`: se você editar uma, o `keel ai update` a ignora, a menos
que use `--force`.

Skills incluídas: `feature-module-generator`, `core-module-generator`,
`component-generator`, `unit-test-generator`, `tracking-assistant`,
`feature-flags-assistant`, `project-kickoff`, `design-review`, `project-setup`,
`git-flow-assistant`, `github-release-creator`, `changelog-writer`. Elas estão em
inglês, junto com as regras.

Para começar um app a partir de uma ideia, use a `project-kickoff` antes do
`keel init`: ela define o produto, o mapa das telas, o layout, a tecnologia e as
tarefas, nessa ordem, e escreve cada um em `docs/`. Ela também diz como
manter o `docs/history.md`: o que mudou, por quê, e o que foi tentado e recusado.

Para saber se uma tela está boa, use a `design-review` no desenho e de novo na tela
pronta: ela dá nota de 0 a 10 a oito áreas, com critérios publicados, e diz o que
corrigir. A meta é 9 ou mais em todas.

## CI

`keel ci` copia `ci.yml` (formatação, analyze, testes) e `pr-standards.yml` para
`.github/workflows/`, e a PR policy para `.github/pr-policy/`. A policy valida o
nome da branch, o título do PR, as branches de origem e destino permitidas e o
tamanho do PR, tudo configurável em `policy.config.json`. Veja
[pr-policy/README.md](pr-policy/README.md).

## Desenvolvendo o Keel

```bash
dart pub get
dart test
dart analyze
(cd pr-policy && node --test)
bash tool/e2e.sh     # monta um workspace completo e roda analyze e testes (precisa de Flutter)
```

## Contribuindo

O Keel foi pensado para evoluir com quem o usa. Leia o
[CONTRIBUTING.md](CONTRIBUTING.md) e o [ROADMAP](ROADMAP.md). Boas primeiras
contribuições: um pacote de provider para um fornecedor, um playbook novo, uma
opção de gerador, uma regra do `keel doctor` ou suporte a outra ferramenta de IA.

## Licença

[MIT](LICENSE)
