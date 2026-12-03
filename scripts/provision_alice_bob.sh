#!/usr/bin/env bash
set -euo pipefail
IP="192.168.135.132"
DOMAIN="ims.mnc001.mcc001.3gppnetwork.org"
A="http://${IP}:8080"
j() { curl -s -X PUT "$A/$1" -H 'Content-Type: application/json' -d "$2"; echo; }

j apn/ '{"apn":"internet","apn_ambr_dl":0,"apn_ambr_ul":0}'
j apn/ '{"apn":"ims","apn_ambr_dl":0,"apn_ambr_ul":0}'

# Alice (10001)
j auc/ '{"imsi":"001010000010001","ki":"5BAD8598D1F631E3ED76F9333B8AA26F","opc":"BA5205DDC6FCA1DF6B83A1CC69859514","amf":"8000","sqn":1}'
j subscriber/ '{"imsi":"001010000010001","enabled":true,"auc_id":1,"default_apn":1,"apn_list":"1,2","msisdn":"10001","ue_ambr_dl":0,"ue_ambr_ul":0}'
j ims_subscriber/ '{"imsi":"001010000010001","msisdn":"10001","msisdn_list":"[10001]","ifc_path":"default_ifc.xml","scscf":"sip:scscf.ims.mnc001.mcc001.3gppnetwork.org:6060","scscf_realm":"ims.mnc001.mcc001.3gppnetwork.org","scscf_peer":"scscf.ims.mnc001.mcc001.3gppnetwork.org"}'

# Bob (10002)
j auc/ '{"imsi":"001010000010002","ki":"5BAD8598D1F631E3ED76F9333B8AA26F","opc":"BA5205DDC6FCA1DF6B83A1CC69859514","amf":"8000","sqn":1}'
j subscriber/ '{"imsi":"001010000010002","enabled":true,"auc_id":2,"default_apn":1,"apn_list":"1,2","msisdn":"10002","ue_ambr_dl":0,"ue_ambr_ul":0}'
j ims_subscriber/ '{"imsi":"001010000010002","msisdn":"10002","msisdn_list":"[10002]","ifc_path":"default_ifc.xml","scscf":"sip:scscf.ims.mnc001.mcc001.3gppnetwork.org:6060","scscf_realm":"ims.mnc001.mcc001.3gppnetwork.org","scscf_peer":"scscf.ims.mnc001.mcc001.3gppnetwork.org"}'
