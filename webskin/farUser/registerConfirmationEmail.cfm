
<cfimport taglib="/farcry/core/tags/webskin" prefix="skin" />
<cfimport taglib="/farcry/core/tags/admin" prefix="admin" />

<!--- not available while the FarCry User Directory is not enabled for sign-in --->
<cfif structKeyExists(application.security, "isUDEnabled") and not application.security.isUDEnabled("CLIENTUD")>
	<cfset application.security.showDirectoryNotEnabled() />
	<cfexit method="exittemplate">
</cfif>


<cfset stProfile = createObject("component", application.stcoapi["dmProfile"].packagePath).getProfile(userName="#stobj.userid#", ud="CLIENTUD") />

<cfmail from="#application.fapi.getConfig("general","adminemail")#" to="#stProfile.emailAddress#" subject="#application.fapi.getResource('coapi.farLogin.register.confirmationemail@subject','New User Confirmation Email')#" type="html">
	<admin:resource key="coapi.farLogin.register.confirmationemail@html" var1="#encodeForHTML(stProfile.firstname)#" var2="#encodeForHTML(stProfile.lastname)#" var3="#application.fapi.getLink(objectid=stObj.objectid,view='registerConfirmationAccepted',includeDomain=true)#"><cfoutput>
		<p>Hello {1} {2}</p>
		<a href="{3}">Click here to confirm your confirmation</a>
	</cfoutput></admin:resource>
</cfmail>

<skin:location objectid="#stobj.objectid#" type="farUser" view="registerConfirmation" /> 
