# a12s: LineageOS 24.0 + BlueOS для SM-A127F

Includes BlueOS by m89wppy: https://github.com/m89wppy/BlueOS
Деревья и ядро: https://github.com/a12s-dev

## Сервер (один раз)
Ubuntu 22.04/24.04, ~350 ГБ SSD, 32 ГБ RAM (плюс swap).

1. Поставить пакеты для сборки по wiki.lineageos.org (Build for yourself), плюс repo, git-lfs, ccache, gh.
2. git config --global user.name / user.email
3. Репа → Settings → Actions → Runners → New self-hosted runner, выполнить команды на сервере.
4. Actions → a12s BlueOS → Run workflow.

Репу держать приватной: на self-hosted раннере чужой код выполнится на твоей машине.
