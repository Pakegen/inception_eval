-include srcs/.env
export

COMPOSE   := docker compose -f srcs/docker-compose.yml
DATA_DIR  := /home/$(LOGIN)/data

all: check prepare up

check:
	@test -f srcs/.env || (echo "ERREUR: srcs/.env manquant (voir srcs/.env.example)"; exit 1)
	@test -f secrets/db_password.txt || (echo "ERREUR: secrets/ manquant (voir DEV_DOC.md)"; exit 1)
	@test -n "$(LOGIN)" || (echo "ERREUR: LOGIN non defini dans srcs/.env"; exit 1)

prepare:
	@mkdir -p $(DATA_DIR)/wordpress
	@mkdir -p $(DATA_DIR)/mariadb

up:
	$(COMPOSE) up --build -d

down:
	$(COMPOSE) down

stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

logs:
	$(COMPOSE) logs -f

ps:
	$(COMPOSE) ps

hosts:
	@grep -q "$(DOMAIN_NAME)" /etc/hosts || \
		echo "127.0.0.1 $(DOMAIN_NAME)" | sudo tee -a /etc/hosts

clean: down
	@docker system prune -af

fclean: clean
	@docker volume rm -f srcs_db_data srcs_wp_data 2>/dev/null || true
	@sudo rm -rf $(DATA_DIR)

re: fclean all

.PHONY: all check prepare up down stop start logs ps hosts clean fclean re
