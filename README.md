# CaseForge

AI-Powered Support Case Engineering Agent for Red Hat Global Support Services.

CaseForge is a suite of Claude Code skills and commands that automate the support case investigation workflow -- from log analysis and config validation to customer response drafting and KCS knowledge capture.

## What's Included

```
skills/                     7 custom Claude Code skills
  bug-triage/               Search upstream JIRAs/GitHub for known bugs
  case-monitor/             Monitor cases for new comments/attachments
  casework/                 Analyze logs and draft customer case comments
  config-validator/         Validate configs against known pitfalls
  kafka-zk-to-kraft-migration/  ZK-to-KRaft migration runbook
  log-parser/               Parse product-specific logs (Artemis, Kafka, etc.)
  reproducer/               Generate local reproducer environments

commands/                   2 custom commands (orchestrators)
  case-init.md              Initialize case directory + download attachments
  kcs.md                    Write KCS Solution documents
  ref/                      Example KCS articles for format reference
  KCS Solutions...v3.0.pdf  Official KCS content standard

scripts/                    Shell scripts
  case-init.sh              Case directory creation script
  download-rh-docs.sh       Download Red Hat docs for offline use

product-context/            Product-specific knowledge bases
  artemis/                  AMQ Broker error codes, templates
  kafka/                    Kafka/Debezium patterns, templates
  camel/                    Camel error patterns, templates
  apicurio/                 Apicurio Registry patterns, templates

settings/                   Reference configuration
  settings.json.example     Claude Code settings template
```

## Working Directory

CaseForge expects your case working directory to be `~/work/cases/`. Several scripts and commands reference this path (e.g., `case-init.sh` creates directories under `~/work/cases/<product>/`, the `/kcs` command saves output to `~/work/cases/kcs/`). If you use a different location, update the paths in `scripts/case-init.sh` and `commands/kcs.md`.

## Setup

### 1. Clone the repo

```bash
git clone <repo-url> ~/work/CaseForge
```

### 2. Symlink skills into Claude Code

```bash
# Back up existing skills if any
mv ~/.claude/skills ~/.claude/skills.bak 2>/dev/null

# Symlink the repo's skills directory
ln -s ~/work/CaseForge/skills ~/.claude/skills
```

### 3. Symlink commands into Claude Code

```bash
# Back up existing commands if any
mv ~/.claude/commands ~/.claude/commands.bak 2>/dev/null

# Symlink the repo's commands directory
ln -s ~/work/CaseForge/commands ~/.claude/commands
```

### 4. Copy settings (optional)

```bash
cp ~/work/CaseForge/settings/settings.json.example ~/.claude/settings.json
```

### 5. Set up scripts

```bash
# Copy scripts to your cases directory
cp ~/work/CaseForge/scripts/case-init.sh ~/work/cases/
cp ~/work/CaseForge/scripts/download-rh-docs.sh ~/work/cases/scripts/
chmod +x ~/work/cases/case-init.sh ~/work/cases/scripts/download-rh-docs.sh
```

### 6. Set up product context (optional)

Copy the product CLAUDE.md files to your case working directories:

```bash
for product in artemis kafka camel apicurio; do
  mkdir -p ~/work/cases/$product/templates
  cp ~/work/CaseForge/product-context/$product/CLAUDE.md ~/work/cases/$product/
  cp -r ~/work/CaseForge/product-context/$product/templates/* ~/work/cases/$product/templates/ 2>/dev/null
done
```

### 7. Personalize the casework skill

Replace `YOUR_NAME` with your name in the casework skill so case comments are drafted in your style:

```bash
sed -i '' 's/YOUR_NAME/Your Name/g' ~/.claude/skills/casework/SKILL.md
```

### 8. Configure credentials (for case-monitor)

```bash
export RH_SSO_USER="your-kerberos-id"
export RH_SSO_PASS="your-password"
```

## Quick Reference

| Skill / Command | Usage | What It Does |
|---|---|---|
| `/case-init artemis 04406960` | Command | Create case dir, download attachments, auto-analyze |
| `/casework` | Skill | Analyze logs and draft customer comment |
| `/log-parser` | Skill | Parse logs with product-specific error code knowledge |
| `/config-validator` | Skill | Check configs against known pitfalls |
| `/bug-triage` | Skill | Search upstream JIRAs/GitHub for known bugs |
| `/kcs` | Command | Write a KCS article from case context |
| `/reproducer` | Skill | Generate docker-compose reproducer environment |
| `/case-monitor` | Skill | Check cases for new comments/attachments |
| `/loop 10m /case-monitor` | Loop | Continuously monitor cases every 10 minutes |

## Contributing

1. Clone the repo and set up symlinks (see Setup above)
2. Edit or add skills in `skills/<skill-name>/SKILL.md`
3. Edit or add product knowledge in `product-context/<product>/CLAUDE.md`
4. Submit a PR with a description of what expertise you added

Skills are plain markdown files -- no code compilation needed. Each skill encodes domain expertise that benefits the entire team.

## Team

- Xiaohui (Vicky) Wu
- Zhuo Tan
- Fei Yang
