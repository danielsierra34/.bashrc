alias venv_iniciar='python3 -m venv .venv'
alias venv_activar='source .venv/bin/activate'
alias venv_desactivar='deactivate'

alias bitnami_reiniciar='sudo /opt/bitnami/ctlscript.sh restart'
alias bitnami_bncert='sudo /opt/bitnami/bncert-tool'
alias bitnami_phpini='sudo nano /opt/bitnami/php/etc/php.ini'
alias errorlog='cat  /opt/bitnami/apache2/logs/error_log'
alias clear-errorlog='sudo truncate -s0  /opt/bitnami/apache2/logs/error_log'

alias bashrc='. ~/.bashrc'

_bashrc_listar() {
    local ssh_dir public_key private_key found=0
    ssh_dir="$HOME/.ssh"

    if [ ! -d "$ssh_dir" ]; then
        printf 'No existe %s\n' "$ssh_dir"
        return 1
    fi

    for public_key in "$ssh_dir"/*.pub; do
        [ -f "$public_key" ] || continue
        found=1
        private_key="${public_key%.pub}"
        if [ -f "$private_key" ]; then
            printf '%s (privada + publica)\n' "${private_key##*/}"
        else
            printf '%s (solo publica)\n' "${public_key##*/}"
        fi
    done

    for private_key in "$ssh_dir"/id_*; do
        [ -f "$private_key" ] || continue
        case "$private_key" in
            *.pub) continue ;;
        esac
        if [ ! -f "$private_key.pub" ]; then
            found=1
            printf '%s (solo privada)\n' "${private_key##*/}"
        fi
    done

    if [ "$found" -eq 0 ]; then
        printf 'No encontre llaves SSH en %s\n' "$ssh_dir"
    fi
}

alias bashrc_listar='_bashrc_listar'

