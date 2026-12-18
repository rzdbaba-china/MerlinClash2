#!/bin/sh

export KSROOT=/koolshare
source $KSROOT/scripts/base.sh
eval $(dbus export merlinclash_)
alias echo_date='echo 【$(date +%Y年%m月%d日\ %X)】:'
LOG_FILE=/tmp/upload/merlinclash_log.txt

yamlpath=$1

sh /koolshare/scripts/clash_string.sh $yamlpath
#20210603增加BOM字符处理
BOM=$(grep -I -r -l $'\xEF\xBB\xBF' $yamlpath)
if [ -n "$BOM" ]; then
	sed -i $'s/\xef\xbb\xbf//' $yamlpath
fi
para1=$(sed -n '/^port:/p' $yamlpath)
para1_1=$(sed -n '/^mixed-port:/p' $yamlpath)
if [ -n "$para1_1" ] ; then
    sed -i 's/^mixed-port:/port:/g' $yamlpath
	echo_date "配置文件存在mixed-port:参数，修改成port:" >> $LOG_FILE
   fi
para2=$(sed -n '/^socks-port:/p' $yamlpath)
proxies_line=$(cat $yamlpath | grep -n "^proxies:" | awk -F ":" '{print $1}')

#COMP 左>右，值-1；左等于右，值0；左<右，值1
port_line=$(cat $yamlpath | grep -n "^port:" | awk -F ":" '{print $1}' | head -1)
echo_date "port:行数为$port_line" >> $LOG_FILE
echo_date "proxies:行数为$proxies_line" >> $LOG_FILE
if [ -z "$port_line" ] ; then
	if [ -n "$proxies_line" ] ; then
		# 兼容仅输出片段(proxies/proxy-groups/rules)的订阅(如 Sub-Store)：自动补一行 port 便于后续截取
		sed -i '1i port: 3333' "$yamlpath"
		port_line=1
		proxies_line=$((proxies_line + 1))
		para1="port: 3333"
		echo_date "配置文件未包含port:参数，已自动补充 port: 3333（仅用于通过校验，实际使用插件标准头部配置）" >> $LOG_FILE
	else
		echo_date "配置文件缺少port:参数，无法创建yaml文件" >> $LOG_FILE
		return 0
	fi
fi
if [ -z "$proxies_line" ]; then
    echo_date "配置文件缺少proxies:参数，无法创建yaml文件" >> $LOG_FILE
	return 0
fi
if [ -z "$para1" ] && [ -z "$para1_1" ]; then
	echo_date "配置文件不是合法的yaml文件，请检查订阅连接是否有误" >> $LOG_FILE
	return 0
else
	echo_date "配置文件检查通过，继续下一步" >> $LOG_FILE
	return 1
fi



