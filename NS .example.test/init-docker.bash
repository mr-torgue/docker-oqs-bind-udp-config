#! /bin/bash
: '
runs when the container is started
generates a key and signs the zone according to the provided algorithm
'

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <ALGORITHM>" >&2
    exit 1
fi

ALG=$1

# copy the config files so that we can edit them
cp /named.conf /usr/local/etc/named.conf
cp /db.example.test /usr/local/etc/bind/zones/db.example.test

# remove old keys and generate new ones 
cd /usr/local/etc/bind/zones
rm -rf *.key
rm -rf *.private
dnssec-keygen -a $ALG -n ZONE example.test
dnssec-keygen -a $ALG -n ZONE -f KSK example.test

# sign the zone and export DS record
dnssec-signzone -o example.test -N INCREMENT -t -S -K /usr/local/etc/bind/zones db.example.test
cp /usr/local/etc/bind/zones/dsset-example.test. /tmp/

# print some info
cat /usr/local/etc/named.conf
ifconfig
cat /usr/local/etc/bind/zones/db.example.test
cat /usr/local/etc/bind/zones/dsset-example.test.
sha256sum /usr/local/etc/bind/zones/dsset-example.test.
/bin/bash
