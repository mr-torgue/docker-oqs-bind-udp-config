#! /bin/bash

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <ALGORITHM>" >&2
    exit 1
fi

ALG=$1

# copy the config files so that we can edit them
cp /named.conf /usr/local/etc/named.conf
cp /db.test /usr/local/etc/bind/zones/db.test

# remove old keys and generate new ones 
cd /usr/local/etc/bind/zones
rm -rf *.key
rm -rf *.private
dnssec-keygen -a $ALG -n ZONE local
dnssec-keygen -a $ALG -n ZONE -f KSK local

# add DS record from example.test.
if [[ ! -f /dsset-example.test. ]]; then
    echo "Could not find DS record dsset-example.test.!"
    exit 1
fi
DSREC=$(cat /dsset-example.test.)
egrep "$(echo -n $DSREC)" "/usr/local/etc/bind/zones/db.test" > /dev/null
if [[ $? != 0 ]]
then
    echo "" >> "/usr/local/etc/bind/zones/db.test"
    echo $DSREC >> "/usr/local/etc/bind/zones/db.test"
fi
# sign the zone and export DS record
cd /usr/local/etc/bind/zones/
dnssec-signzone -o local -N INCREMENT -t -S -K /usr/local/etc/bind/zones db.test
cp /usr/local/etc/bind/zones/dsset-test. /tmp/

# print some info
cat /usr/local/etc/named.conf
ifconfig
cat /usr/local/etc/bind/zones/db.test
cat /usr/local/etc/bind/zones/dsset-test.
sha256sum /usr/local/etc/bind/zones/dsset-test.
sha256sum /dsset-example.test. 
/bin/bash
