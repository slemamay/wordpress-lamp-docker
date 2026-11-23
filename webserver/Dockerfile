# ============================================================
# Image "serveur web" : Nginx (reverse proxy FastCGI vers PHP-FPM)
# Projet 1 - Membre 2
# ============================================================
FROM nginx:1.27-alpine

LABEL description="Nginx pour WordPress (FastCGI vers wordpress:9000)"

# Remplace la configuration par défaut par la nôtre
RUN rm -f /etc/nginx/conf.d/default.conf
COPY nginx/default.conf /etc/nginx/conf.d/default.conf



EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD wget -q --spider http://127.0.0.1/nginx-health || exit 1

CMD ["nginx", "-g", "daemon off;"]
