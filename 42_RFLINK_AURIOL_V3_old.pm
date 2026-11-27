#################################################################################
# 42_RFLINK_AURIOL_V3.pm
# Modul for FHEM to decode RFLINK_AURIOL_V3 messages
#
# (c) 2025-2025 Copyright: hjgode
#
#  This script is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
#
##################################
#
# $Id: 42_RFLINK_AURIOL_V3_old.pm 8480 2025-11-10 09:57:45Z hgode $
package main;

use strict;
use warnings;

my $time_old = 0;

sub
RFLINK_AURIOL_V3_Initialize($)
{
  my ($hash) = @_;
  
  #    20;CB;Auriol V3;ID=8202;TEMP=8.0;HUM=97;
  # replaced in 40_RFLINK to (blanks to underscores)
  #    20;CB;Auriol_V3;ID=8202;TEMP=8.0;HUM=97;
  
  $hash->{Match}     = "^[0-9]{2};[0-9A-F]{2};Auriol V3;.*";
  
  $hash->{DefFn}     = "RFLINK_AURIOL_V3_Define";
  $hash->{UndefFn}   = "RFLINK_AURIOL_V3_Undef";
  $hash->{ParseFn}   = "RFLINK_AURIOL_V3_Parse";
  $hash->{AttrList}  = "IODev ignore:0,1 do_not_notify:1,0 showtime:1,0"
                      ." $readingFnAttributes";
  $hash->{Attr}      = "RFLINK_AURIOL_V3_Attr";
  
  $hash->{AutoCreate}=
        { "RFLINK_AURIOL_V3.*" => { ATTR => "event-min-interval:.*:300 event-on-change-reading:.*", FILTER => "%NAME", GPLOT => "temp4hum4:Temp/Hum,", autocreateThreshold => "2:180"} };

  $hash->{PARTIAL} = "";
}

#####################################
sub
RFLINK_AURIOL_V3_Define
{
  my ($hash, $def) = @_;
  my @a = split("[ \t][ \t]*", $def);

  Debug("RFLINK_AURIOL_V3_Define ...");
  
  #test number of args
	my $a = int(@a);
	#print "a0 = $a[0]";
  return "wrong syntax: define <name> RFLINK_AURIOL_V3 code" if(int(@a) != 3);

  my $name = $a[0];
  my $code = $a[2]; # ist sensorname

  Debug("RFLINK_AURIOL_V3_Define with name=$name code=$code");

  $hash->{CODE} = $code;
	# Adresse rückwärts dem Hash zuordnen (für ParseFn)
  $modules{RFLINK_AURIOL_V3}{defptr}{$code} = $hash;  #marker 1, siehe Marker 2
  AssignIoPort($hash);

  Debug("RFLINK_AURIOL_V3_Define ...return");
  
  return undef;
}

#####################################
sub
RFLINK_AURIOL_V3_Undef
{
  my ($hash, $name) = @_;
  delete($modules{RFLINK_AURIOL_V3}{defptr}{$name});
  return undef;
}

sub parse_RFLINK_AURIOL_V3_msg {
  Debug("parse_RFLINK_AURIOL_V3_msg...");
  my $msg = shift;
  Debug("parse_RFLINK_AURIOL_V3_msg: msg = $msg");
  
  #20;CB;Auriol V3;ID=8202;TEMP=8.0;HUM=97;
  #my ($typ,$myName,$id,$tmp,$hum,$bat,$chn)
  my @x = split(/[;=]/, $msg);

  Debug("parse_RFLINK_AURIOL_V3_msg array scalar = ".scalar(@x));
  if ( scalar(@x) != 9 ) {
    Debug ("parse_RFLINK_AURIOL_V3_msg: check1 failed");
    return;    
  }
  
  my $out="";
  for (my $i=0; $i < scalar(@x); $i++){
    $out .= $i . ":" .  $x[$i] . ", ";
  }
  Debug("parse_RFLINK_AURIOL_V3_msg: parsed to: $out");

  my $name=$x[2];
  $name =~ s/ /_/; # replace blanks inside name
  
  my $id=$x[4];
  my $tmp= $x[6]; #( hex($x[6]) & hex("7FFF") * 0.1 );
  my $hum= $x[8]; #(hex($x[8]); #Xiron gives humidity in hex?
  #sprintf("%X", $x[8]); # $x[8];
  my $bat=""; # Auroil has no bat
  # try to get the device with the name
  my $myName = $name . $id;

  my $chn = ""; #no chn for Auriol
  Debug("parse_RFLINK_AURIOL_V3_msg ####### return $name,$id,$tmp,$hum,$bat,$chn");
  return ($name,$id,$tmp,$hum,$bat,$chn);
}

sub
RFLINK_AURIOL_V3_Parse($$)
{
  my ($iohash, $msg) = @_;

  my $time = time();
  if ($time_old ==0) {
  	Log 5, "RFLINK_AURIOL_V3_Parse: decoding delay=0 hex=$msg";
  } else {
  	my $time_diff = $time - $time_old ;
  	Log 5, "RFLINK_AURIOL_V3_Parse: decoding delay=$time_diff hex=$msg";
  }
  $time_old = $time;
  
  my $ioname = $iohash->{NAME};

  #parse msg
    # Get values from decoder
  Debug("RFLINK Auriol V3_Parse : call parse_RFLINK_AURIOL_V3_msg");
  my ($sensorname,$id,$tmp,$hum,$bat,$chn) = parse_RFLINK_AURIOL_V3_msg($msg);
  
  Debug("RFLINK_AURIOL_V3_Parse msg=$sensorname,$id,$tmp,$hum,$bat,$chn");

  # 0x1E        Thermo/hygro-sensor
  my $sensorTyp="Thermo/hygro-sensor";

  $sensorname = $sensorname . "_" . $id;

  Debug("RFLINK_AURIOL_V3_Parse msg with id=$sensorname,$id,$tmp,$hum,$bat,$chn");

  # Get longid setting from IO_Device
  my $model= "RFLINK_AURIOL_V3";
  Debug("RFLINK_AURIOL_V3_Parse, get longids setting...");
  my $longids = AttrVal($iohash->{NAME},'longids',0);
  if ( ($longids ne "0") && ($longids eq "1" || $longids eq "ALL" || (",$longids," =~ m/,$model,/x)))
  {
    Debug("RFLINK_AURIOL_V3_Parse: longids = $longids");
    if ( length($chn) > 0) {
      $sensorname .= "_" . $chn; # add chn if longids is set in iodevice
    }
  }else{
    Debug("RFLINK_AURIOL_V3_Parse: longids is not set or used");
  }   

  Debug("RFLINK_AURIOL_V3_Parse: deviceCode to check = $sensorname");
  
  # Check if device is defined
#  my $def = $modules{RFLINK_AURIOL_V3}{defptr}{$sensorname}; # $modules{RFLINK_AURIOL_V3}{defptr}{$iohash->{NAME} . "." . $sensorname};
#  my $name = $def->{NAME};
#  Debug("RFLINK parse: test if defined with $name");
  #return "" if(IsIgnored($name));
  
  # wenn bereits eine Gerätedefinition existiert (via Definition Pointer aus Define-Funktion)
  # marker 2, siehe Marker 1
  my $hash = $modules{RFLINK_AURIOL_V3}{defptr}{$sensorname};
  if ($hash){
    Debug ("RFLINK_AURIOL_V3_Parse: hash is: $hash");
  }else{
    Debug ("RFLINK_AURIOL_V3_Parse: hash is undef");
  }
  if($hash){
    # Nachricht für $hash verarbeiten
    readingsBeginUpdate($hash);
		readingsBulkUpdate($hash, 'temperature', $tmp);
    readingsBulkUpdate($hash, 'humidity', $hum);
    readingsBulkUpdate($hash, 'state', 'T: '.$tmp.' H:'.$hum);
		readingsEndUpdate($hash,1);

    Debug "RFLINK_AURIOL_V3_Parse - return: ".$hash->{NAME};
		return $hash->{NAME}; # Rückgabe des Gerätenamens, für welches die Nachricht bestimmt ist.

  }else{
  	# Keine Gerätedefinition verfügbar
    # define Xiron_4102 RFLINK_Xiron Xiron_4102
    
    # Sollte keine passende Definition gefunden werden, so muss die Parse-Funktion folgenden Rückgabewert liefern (zusammenhängende Zeichenkette):
    # UNDEFINED <Namensvorschlag> <Modulname> <Define-Parameter...>
		# Daher Vorschlag define-Befehl: <NAME> <MODULNAME> <ADDRESSE>
    
    Debug("RFLINK_AURIOL_V3_Parse - return: UNDEFINED $sensorname RFLINK_AURIOL_V3 $sensorname");
    
		return "UNDEFINED $sensorname RFLINK_AURIOL_V3 $sensorname";
		
    #return $io_hash->{NAME}; # kein autocreate
		#return undef;
  }
  Debug("RFLINK_AURIOL_V3_Parse SUB return: $sensorname");
  return $sensorname;
}

sub RFLINK_AURIOL_V3_Attr($$$$)
{
	my ( $cmd, $name, $aName, $aValue ) = @_;
    
  	# $cmd  - Vorgangsart - kann die Werte "del" (löschen) oder "set" (setzen) annehmen
	# $name - Gerätename
	# $aName/$aValue sind Attribut-Name und Attribut-Wert
    
	if ($cmd eq "set") {
		if ($aName eq "Regex") {
			eval { qr/$aValue/ };
			if ($@) {
				Log3 $name, 3, "X ($name) - Invalid regex in attr $name $aName $aValue: $@";
				return "Invalid Regex $aValue: $@";
			}
		}
	}
	return undef;
}

1;

=pod
=begin html

<a name="RFLINK_AURIOL_V3"></a>
<h3>RFLINK_AURIOL_V3</h3>
<ul>
  The RFLINK_AURIOL_V3 module interprets RFXCOM RFXMeter messages received by a RFXCOM receiver. You need to define an RFXCOM receiver first.
  See the <a href="#RFXCOM">RFXCOM</a>.

  <br><br>

  <a name="RFLINK_AURIOL_V3define"></a>
  <b>Define</b>
  <ul>
    <code>define &lt;name&gt; RFLINK_AURIOL_V3 &lt;deviceid&gt; [&lt;scalefactor&gt;] [&lt;unitname&gt;]</code> <br>
    <br>
    &lt;deviceid&gt; is the device identifier of the RFXMeter sensor and is a one byte hexstring (00-ff).
    <br>
    &lt;scalefactor&gt; is an optional scaling factor. It is multiplied to the value that is received from the RFXmeter sensor.
    <br>
    &lt;unitname&gt; is an optional string that describes the value units. It is added to the Reading generated to describe the values.
    <br><br>
      Example: <br>
    <code>define RFXWater RFLINK_AURIOL_V3 00 0.5 ltr</code>
      <br>
    <code>define RFXPower RFLINK_AURIOL_V3 01 0.001 kwh</code>
      <br>
    <code>define RFXGas RFLINK_AURIOL_V3 02 0.01 cu_m</code>
      <br>
  </ul>
  <br>

  <a name="RFLINK_AURIOL_V3set"></a>
  <b>Set</b> <ul>N/A</ul><br>

  <a name="RFLINK_AURIOL_V3get"></a>
  <b>Get</b> <ul>N/A</ul><br>

  <a name="RFLINK_AURIOL_V3attr"></a>
  <b>Attributes</b>
  <ul>
    <li><a href="#ignore">ignore</a></li><br>
    <li><a href="#do_not_notify">do_not_notify</a></li><br>
  </ul>
</ul>

=end html
=cut
