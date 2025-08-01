from psycogreen.gevent import patch_psycopg


def post_worker_init(worker):
    patch_psycopg()
