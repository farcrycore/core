<cfcomponent displayName="Security Scope" hint="Encapsulates the generic higher-level security functions and variables" output="false" scopelocation="application.security">

	<cfimport taglib="/farcry/core/tags/farcry" prefix="farcry" />
	
	
	<cffunction name="init" access="public" output="false" returntype="any" hint="Initialises and returns the security scope component">
		<cfset var permission = "" /><!--- Used in deprecated code --->
		<cfset var stPermission = structnew() /><!--- Used in deprecated code --->
		<cfset var i = 0 /><!--- Used in deprecated code --->
		
		<cfset initCache() />
		
		<cfreturn this />
	</cffunction>

	<cffunction name="initCache" access="public" output="false" returntype="void" hint="Initialises the security cache">
		<cfset var comp = "" />
		<cfset var ud = "" />
		<cfset var oUD = "" />
		<cfset var udMeta = "" />
		<cfset var stUserDirectories = structnew() />
		<cfset var lUserDirectoryOrder = "" />
		
		<!--- Cache --->
		<cfset this.stPermissions = structNew() />
		<cfset this.cache = structnew() />
		<cfset this.cache.roles = structnew() />
		<cfset this.cache.permissionlookup = structnew() />
		<cfset this.cache.rolelookup = structnew() />
		
		<!--- Factory --->
		<cfset this.factory.role = createObject("component", application.factory.oUtils.getPath("types","farRole")) />
		<cfset this.factory.permission = createObject("component", application.factory.oUtils.getPath("types","farPermission")) />
		<cfset this.factory.barnacle = createObject("component", application.factory.oUtils.getPath("types","farBarnacle")) />
		
		<cfset this.cryptlib = createObject("component", application.factory.oUtils.getPath("security","cryptLib")).init() />
		
		<!--- User directories: built aside and swapped in whole, so a request that reads the registry while it is being rebuilt sees the previous one and never a partial one --->
		<cfif not structKeyExists(this, "userdirectories")>
			<cfset this.userdirectories = structnew() />
			<cfset this.userdirectoryorder = "" />
		</cfif>
		
		<cfloop list="#application.factory.oUtils.getComponents('security')#" index="comp">
			<cfset oUD = createobject("component",application.factory.oUtils.getPath("security",comp)) />
			<cfset udMeta = getMetadata(oUD) />
			<!--- register concrete user directories only: skip the abstract bases (UserDirectory, MFAUserDirectory), which declare bAbstract. Skipping on the bAbstract attribute rather than a hardcoded base name means an abstract intermediate (MFAUserDirectory) is skipped too; the extends check is transitive, so FarcryUD still registers through it. --->
			<cfif not (structKeyExists(udMeta,"bAbstract") and udMeta.bAbstract) and application.factory.oUtils.extends(application.factory.oUtils.getPath("security",comp),"farcry.core.packages.security.UserDirectory")>
				<cfset ud = oUD.init() />
				<cfset stUserDirectories[ud.key] = ud />
				<cfset lUserDirectoryOrder = listappend(lUserDirectoryOrder,ud.key) />
			</cfif>
		</cfloop>
		<cfset this.userdirectories = stUserDirectories />
		<cfset this.userdirectoryorder = lUserDirectoryOrder />
		
		<cfset this.cache.defaultroles = this.factory.role.getDefaultRoles() />
	</cffunction>

	<cffunction name="onRequestStart" access="public" output="false" returntype="void" hint="This function should be executed on page request start">

	</cffunction>


	<!--- Current user queries --->
	<cffunction name="getCurrentUserID" access="public" output="false" returntype="string" hint="Returns the id of the current user" bDocument="true">
		<cfif isdefined("session.security.userid")>
			<cfreturn session.security.userid />
		<cfelse>
			<cfreturn "" />
		</cfif>
	</cffunction>


	<!--- Current user queries --->
	<cffunction name="isLoggedIn" access="public" output="false" returntype="boolean" hint="Returns true if a user has logged in." bDocument="true">
		<cfif len(getCurrentUserID())>
			<cfreturn true />
		<cfelse>
			<cfreturn false />
		</cfif>
	</cffunction>
	
	<cffunction name="checkPermission" access="public" output="false" returntype="boolean" hint="Returns true if a user has the specified permission" bDocument="true">
		<cfargument name="permission" type="string" required="false" default="" hint="The permission to check" />
		<cfargument name="object" type="string" required="false" default="" hint="If specified, will check barnacle" />
		<cfargument name="role" type="string" required="false" default="" hint="List of roles to check" />
		<cfargument name="type" type="string" required="false" default="" hint="The type for the webskin to check" />
		<cfargument name="webskin" type="string" required="false" default="" hint="The webskin or permission set to check" />
				
		<cfset var hashKey = "" />
		<cfset var result = -1 />
		<cfset var oType = "" />
		<cfset var navID = "" />
		<cfset var bPermitted = 0 />
		<cfset var barnacleID = "">
		<cfset var iRole = "">
		<cfset var bRight = "">
		<cfset var permissionToCheck = "">
		
		<!--- webtop access is not available to a session whose user directory does not hold it under the directory settings, however its roles were arrived at --->
		<cfif not len(arguments.role) and arguments.permission eq "admin" and not len(arguments.object) and not len(arguments.type) and not len(arguments.webskin) and isLoggedIn() and not isUDWebtopEnabled(getCurrentUD())>
			<cfreturn false />
		</cfif>

		<!--- If the role was left empty, use current user's roles --->
		<cfif not len(arguments.role)>
			<cfset arguments.role = getCurrentRoles() />
		</cfif>

			
		<!--- RETURN THE CACHE IF ALREADY PROCESSED. --->
		<cfset hashKey = hash("#arguments.permission#-#arguments.object#-#arguments.role#-#arguments.type#-#arguments.webskin#") />
		<cfif structKeyExists(this.stPermissions, "#hashKey#")>
			<cfreturn this.stPermissions[hashKey] />
		</cfif>
		
		<!--------------------------------------------------------------------------------------------------- 
		IF WE MAKE IT TO HERE, WE NEED TO DETERMINE THE PERMISSION AND THEN STORE IT IN THE APPLICATION CACHE.
		 --------------------------------------------------------------------------------------------------->

		<cfif len(arguments.type) and len(arguments.webskin)>
		
			<cfset result = this.factory.role.checkWebskin(role=arguments.role,type=arguments.type,webskin=arguments.webskin) />
			
		<cfelseif NOT len(arguments.object) AND len(arguments.type) and len(arguments.permission)>
			
			<cfset permissionToCheck = application.security.factory.permission.getID(name="#arguments.type##arguments.permission#")>

			<cfif !len(permissionToCheck)>
				<cfset permissionToCheck = application.security.factory.permission.getID(name="generic#arguments.permission#")>
			</cfif>

			<cfif len(permissionToCheck)>
				
				<cfset barnacleID = application.fapi.getContentType("farCoapi").getCoapiObjectID(arguments.type)>
				

				<cfloop list="#arguments.role#" index="iRole">


					<cfset bRight = this.factory.barnacle.getRight(role="#iRole#", permission="#permissionToCheck#", object="#barnacleID#", objecttype="farCoapi")>
					
					<cfif bRight eq 0>
						<cfset bRight = this.factory.role.getRight(role="#iRole#", permission="#permissionToCheck#") />
						
						<cfif bRight eq 1>
							<cfset result = true />
							<cfbreak>
						<cfelseif result eq -1>
							<cfset result = false />
						</cfif>
					<cfelseif bRight EQ 1>
						<cfset result = true />
						<cfbreak>
					<cfelseif bRight eq -1 and result eq -1>
						<cfset result = false />
					</cfif>


				</cfloop>

			<cfelse>
			
				<!--- This should only happen for checks to object permissions that don't have corresponding type permissions --->
				<cfset result = 1 />
				
			</cfif>
		
		<cfelseif len(arguments.permission)>
		
			<!--- If the permission was specified by name, retrieve the objectid --->
			<cfif not isvalid("uuid",arguments.permission)>
				<cfset arguments.permission = this.factory.permission.getID(arguments.permission) />
				<cfif not len(arguments.permission)>
					<cfset result = 0 />
				</cfif>
			</cfif>
			
			<cfif result LT 0>
				<!--- If an object was provided check the barnacle for that object, otherwise check the basic permission --->
				<cfif len(arguments.object)>
				
					
					<cfif len(arguments.object) AND not len(arguments.type)>
						<cfset arguments.type = application.fapi.findType(arguments.object) />
					</cfif>
					
					<cfif arguments.type EQ "dmNavigation">
						<cfset result = 1 /><!--- permission check on dmNavigation is handled below. --->
					<cfelse>
						<cfset result = this.factory.barnacle.checkPermission(object=arguments.object, objecttype="#arguments.type#", permission=arguments.permission,role=arguments.role) />
					</cfif>
					
					<!--- Also check the permission on the parent nav node --->
					<cfif len(arguments.type) AND structKeyExists(application.stCOAPI, arguments.type) AND structKeyExists(application.stCOAPI[arguments.type], "bUseInTree") AND application.stCOAPI[arguments.type].bUseInTree>
						<cfset oType = application.fapi.getContentType(arguments.type) />
						<cfset navID = oType.getNavID(objectid=arguments.object,typename=arguments.type) />	
						<cfset result = result and (not len(navID) or this.factory.barnacle.checkPermission(object=navID,permission=arguments.permission,role=arguments.role)) />
					</cfif>
					
				<cfelse>
					<cfset result = this.factory.role.getRight(role=arguments.role,permission=arguments.permission) />
				</cfif>
			</cfif>
		<cfelse>
		
			<cfthrow message="Either a webskin or a permission are required for checkPermission" />
			
		</cfif>
		
		<cfset this.stPermissions[hashKey] = result />
		
		<cfreturn this.stPermissions[hashKey] />
		
	</cffunction>

	<cffunction name="getCurrentRoles" access="public" output="false" returntype="string" hint="Returns the roles of the current logged in user" bDocument="true">
		<cfif not (structKeyExists(this, "cache") AND structKeyExists(this.cache, "defaultroles"))>
			<cfset this.cache.defaultroles = this.factory.role.getDefaultRoles() />
		</cfif>
		<cfif isdefined("session.security.roles")>
			<cfreturn application.factory.oUtils.listMerge(this.cache.defaultroles,session.security.roles) />
		<cfelse>
			<cfreturn this.cache.defaultroles />
		</cfif>
	</cffunction>

	<cffunction name="getCurrentUD" access="public" output="false" returntype="string" hint="Returns the UD of the current user" bDocument="true">
		<cfif isdefined("session.security.userid")>
			<cfreturn listlast(session.security.userid,"_") />
		<cfelse>
			<cfreturn "" />
		</cfif>		
	</cffunction>
	
	<cffunction name="hasRole" returntype="boolean" output="false" access="public" hint="Returns true if the current user has the specified role">
		<cfargument name="role" type="string" required="false" default="" hint="Roles to check" />
		
		<cfif isvalid("uuid",arguments.role)>
			<cfreturn listcontainsnocase(getCurrentRoles(),arguments.role) />
		<cfelse>
			<cfreturn listcontainsnocase(getCurrentRoles(),this.factory.role.getID(arguments.role)) />
		</cfif>
	</cffunction>
	

	<!--- User Directory functions --->
	<cffunction name="getAllUD" access="public" output="false" returntype="string" hint="Returns a list of the user directories that can be offered for sign-in: those the directory settings permit and that report themselves ready">
		<cfargument name="context" type="string" required="false" default="site" hint="site: directories that may sign in. webtop: only those that may also hold webtop access. login: whichever of those two the current login is headed for." />
		<cfset var lUD = "" />
		<cfset var thisUD = "" />
		<cfset var bWebtop = false />
		
		<cfif arguments.context eq "login">
			<cfset arguments.context = getLoginContext() />
		</cfif>
		<cfset bWebtop = (arguments.context eq "webtop") />

		<cfloop list="#this.userdirectoryorder#" index="thisud">
			<!--- the directory settings decide first; a directory they leave out is not asked whether it is ready --->
			<cfif (bWebtop ? isUDWebtopEnabled(thisud) : isUDEnabled(thisud)) and this.userdirectories[thisud].isEnabled()>
				<cfset lUD = listappend(lUD,thisud) />
			</cfif>
		</cfloop>
		
		<cfreturn lUD />
	</cffunction>
	
	<cffunction name="getDefaultUD" access="public" output="false" returntype="string" hint="Returns the user directory whose login form is shown first. Empty when no directory is available for the login.">
		<cfargument name="context" type="string" required="false" default="login" hint="site, webtop, or login (the default): whichever of those two the current login is headed for" />

		<cfset var result = "" />
		<cfset var configured = "" />
		<cfset var bWebtop = false />
		
		<cfif arguments.context eq "login">
			<cfset arguments.context = getLoginContext() />
		</cfif>
		<cfset bWebtop = (arguments.context eq "webtop") />

		<!--- a directory named on the url or in config is used only when it is installed and the directory settings permit it for this login --->
		<cfif structKeyExists(url, "ud") AND isDirectoryPermitted(url.ud, bWebtop)>
			<cfset result = url.ud />
		<cfelse>			
			<cfset configured = application.fapi.getConfig("security","defaultUserDirectory","") />
			<cfif not len(configured)>
				<cfset configured = application.fapi.getConfig("general","defaultUserDirectory","") />
			</cfif>

			<cfif len(configured) and isDirectoryPermitted(configured, bWebtop)>
				<cfset result = configured />
			<cfelse>
				<cfset result = listfirst(getAllUD(arguments.context)) />
			</cfif>
		</cfif>

		<cfreturn result />
		
	</cffunction>

	<cffunction name="isUDEnabled" access="public" output="false" returntype="boolean" hint="Returns true if the user directory may be used to sign in under the security.enabledUserDirectories setting. A blank setting permits every directory. This is the deployment's choice of directories; a directory's own isEnabled() still says whether it is ready to use." bDocument="true">
		<cfargument name="ud" type="string" required="true" hint="The user directory key" />

		<cfset var lEnabled = getDirectoryPolicyList("enabledUserDirectories") />

		<cfreturn not len(lEnabled) or listFindNoCase(lEnabled, trim(arguments.ud)) gt 0 />
	</cffunction>

	<cffunction name="isUDWebtopEnabled" access="public" output="false" returntype="boolean" hint="Returns true if sessions from the user directory may hold webtop access: the directory is enabled for sign-in, and the security.webtopUserDirectories setting is blank or names it." bDocument="true">
		<cfargument name="ud" type="string" required="true" hint="The user directory key" />

		<cfset var lWebtop = "" />

		<cfif not isUDEnabled(arguments.ud)>
			<cfreturn false />
		</cfif>

		<cfset lWebtop = getDirectoryPolicyList("webtopUserDirectories") />

		<cfreturn not len(lWebtop) or listFindNoCase(lWebtop, trim(arguments.ud)) gt 0 />
	</cffunction>

	<cffunction name="getLoginContext" access="public" output="false" returntype="string" hint="Returns webtop when a login is headed for the webtop, otherwise site. This is the return url test processLogin() uses to pick a login webskin; it decides what the login screen offers, nothing more.">
		<cfargument name="loginReturnURL" type="string" required="false" hint="The return url to test. Defaults to the session's login return url." />

		<cfif not structKeyExists(arguments, "loginReturnURL")>
			<cfset arguments.loginReturnURL = "" />
			<cfif structKeyExists(session, "loginReturnURL")>
				<cfset arguments.loginReturnURL = session.loginReturnURL />
			</cfif>
		</cfif>

		<!--- a login with no return url goes to the webtop --->
		<cfif not len(arguments.loginReturnURL) or findNoCase(application.url.webtop, arguments.loginReturnURL)>
			<cfreturn "webtop" />
		</cfif>

		<cfreturn "site" />
	</cffunction>

	<cffunction name="isDirectoryPermitted" access="private" output="false" returntype="boolean" hint="True when the user directory is installed and the directory settings permit it for a site or webtop login">
		<cfargument name="ud" type="string" required="true" />
		<cfargument name="bWebtop" type="boolean" required="true" />

		<cfif not structKeyExists(this.userdirectories, arguments.ud)>
			<cfreturn false />
		</cfif>

		<cfreturn arguments.bWebtop ? isUDWebtopEnabled(arguments.ud) : isUDEnabled(arguments.ud) />
	</cffunction>

	<cffunction name="getDirectoryPolicyList" access="private" output="false" returntype="string" hint="Returns a directory setting (security.enabledUserDirectories or security.webtopUserDirectories) as a clean list of keys. An empty list means the setting restricts nothing.">
		<cfargument name="setting" type="string" required="true" hint="The security config property to read" />

		<cfset var raw = application.fapi.getConfig("security", arguments.setting, "") />
		<cfset var result = "" />
		<cfset var key = "" />

		<cfif isArray(raw)>
			<cfset raw = arrayToList(raw) />
		</cfif>
		<cfif not isSimpleValue(raw)>
			<!--- a value that cannot be read as a list permits nothing --->
			<cfreturn "?" />
		</cfif>
		<cfif not len(raw)>
			<cfreturn "" />
		</cfif>

		<cfloop list="#raw#" index="key">
			<cfset key = trim(key) />
			<cfif len(key) and not listFindNoCase(result, key)>
				<cfset result = listAppend(result, key) />
			</cfif>
		</cfloop>

		<cfreturn result />
	</cffunction>

	<cffunction name="removeWebtopRoles" access="public" output="false" returntype="string" hint="Returns the roles given, without any that grant the admin permission (webtop access)">
		<cfargument name="roles" type="string" required="true" hint="List of role objectids" />

		<cfset var result = "" />
		<cfset var thisrole = "" />

		<cfloop list="#arguments.roles#" index="thisrole">
			<cfif not checkPermission(permission="admin", role=thisrole)>
				<cfset result = listAppend(result, thisrole) />
			</cfif>
		</cfloop>

		<cfreturn result />
	</cffunction>

	<cffunction name="showDirectoryNotEnabled" access="public" output="true" returntype="void" hint="For a webskin that belongs to a user directory which is not enabled for sign-in: responds as page not found, and keeps that response out of the webskin and page caches. The webskin exits after calling it.">
		<cfset var i = 0 />

		<cfif structKeyExists(request, "aAncestorWebskins")>
			<cfloop from="1" to="#arrayLen(request.aAncestorWebskins)#" index="i">
				<cfset request.aAncestorWebskins[i].okToCache = 0 />
			</cfloop>
		</cfif>

		<cfset application.fc.lib.error.showErrorPage("404 Page missing", application.fc.lib.error.create404Error()) />
	</cffunction>

	<cffunction name="checkDirectoryPolicy" access="public" output="false" returntype="void" hint="Writes a log event when a directory setting names a user directory that is not installed, or leaves no directory able to hold webtop access. It only logs: it changes nothing and cannot stop the application starting.">
		<cfset var setting = "" />
		<cfset var lKeys = "" />
		<cfset var lUnknown = "" />
		<cfset var key = "" />
		<cfset var bWebtopPossible = false />

		<cftry>
			<cfloop list="enabledUserDirectories,webtopUserDirectories" index="setting">
				<cfset lKeys = getDirectoryPolicyList(setting) />
				<cfset lUnknown = "" />

				<cfloop list="#lKeys#" index="key">
					<cfif not structKeyExists(this.userdirectories, key)>
						<cfset lUnknown = listAppend(lUnknown, key) />
					</cfif>
				</cfloop>

				<cfif len(lUnknown)>
					<!--- every key unknown means the setting matches nothing at all --->
					<cfset application.fapi.logEvent(category="security", level=(listLen(lUnknown) eq listLen(lKeys) ? "error" : "warning"), message="a user directory setting names a directory that is not installed", stFields={ event="directoryPolicyInvalid", setting=setting, keys=lUnknown }) />
				</cfif>
			</cfloop>

			<cfloop collection="#this.userdirectories#" item="key">
				<cfif isUDWebtopEnabled(key)>
					<cfset bWebtopPossible = true />
					<cfbreak />
				</cfif>
			</cfloop>
			<cfif not bWebtopPossible and not structIsEmpty(this.userdirectories)>
				<cfset application.fapi.logEvent(category="security", level="error", message="the user directory settings leave no installed directory able to hold webtop access", stFields={ event="directoryPolicyInvalid", setting="webtopUserDirectories", keys=getDirectoryPolicyList("webtopUserDirectories") }) />
			</cfif>

			<cfcatch type="any">
				<!--- a diagnostic only: record the problem if that is possible and carry on --->
				<cftry>
					<cfset application.fc.lib.error.logData(application.fc.lib.error.normalizeError(cfcatch)) />
					<cfcatch type="any"></cfcatch>
				</cftry>
			</cfcatch>
		</cftry>
	</cffunction>
	
	<cffunction name="getGroupUsers" access="public" returntype="array" description="Returns an array of the members of the specified groups" output="false" bDocument="true">
		<cfargument name="groups" type="any" required="true" hint="The list or array of groups" />
		
		<cfset var i = 0 />
		<cfset var j = 0 />
		<cfset var aResult = arraynew(1) />
		<cfset var ud = "" />
		<cfset var group = "" />
		<cfset var aUsers = arraynew(1) />
		<cfset var user = "" />
		
		<cfif not isarray(arguments.groups)>
			<cfset arguments.groups = listtoarray(arguments.groups) />
		</cfif>
		
		<cfif arraylen(arguments.groups)>
			<cfloop from="1" to="#arraylen(arguments.groups)#" index="i">
				<cfset ud = listlast(arguments.groups[i],"_") />
				<cfset group = listfirst(arguments.groups[i],"_") />
				<cfif structkeyexists(this.userdirectories,ud)>
					<cfset aUsers = this.userdirectories[ud].getGroupUsers(group=group) />
					<cfif arraylen(aUsers)>
						<cfloop from="1" to="#arraylen(aUsers)#" index="j">
							<cfset arrayappend(aResult,"#aUsers[j]#_#ud#") />
						</cfloop>
					</cfif>
				</cfif>
			</cfloop>
		</cfif>

		<cfreturn aResult />
	</cffunction>
	
	<cffunction name="getLoginForm" access="public" output="false" returntype="string" hint="Returns the name of the login form component for the specified user directory">
		<cfargument name="ud" type="string" required="true" hint="The user directory to query" />
		
		<cfreturn this.userdirectories[arguments.ud].getLoginForm() />
	</cffunction>

	<cffunction name="processLogin" access="public" output="false" returntype="struct" hint="Attempts to authenticate a login and if unsuccessful, sets up any subsequent login forms for the page. Returns a struct containing all the nessesary information for a user directories login form.">

		<!--- Attempt to Authenticate the current form post if one has been submitted. --->
		<cfset var stResult = authenticate() />
		<cfset var bLoginUnavailable = false />
		
		<!--- Setup Default return structure --->
		<cfparam name="stResult.authenticated" default="false" /><!--- Did the user successfully login --->
		<cfparam name="stResult.mfaPending" default="false" /><!--- True while a second factor challenge is pending --->
		<cfparam name="stResult.message" default="" /><!--- Any message that the user directory may have returned --->
		<cfparam name="stResult.loginReturnURL" default="#session.loginReturnURL#" /><!--- The return url after a successful login --->
		
		<cfif not len(stResult.loginReturnURL)>
			<cfset stResult.loginReturnURL = application.url.webtop />
		</cfif>

		<!--- WHICH USERDIRECTORY SHOULD WE BE RENDERING THE FORM FOR --->
		<cfset stResult.ud = getDefaultUD(getLoginContext(stResult.loginReturnURL)) />
		
		<!--- Allow for custom message --->
		<cfif structKeyExists(session.fc, "loginMessage") AND len(session.fc.loginMessage) AND NOT len(stResult.message)>
			<cfset stResult.message = session.fc.loginMessage />
			<cfset structDelete(session.fc, "loginMessage") />
		</cfif>
		
		<!--- DETERMINE THE FORM TYPENAME FOR THE CURRENT USER DIRECTORY SELECTED ABOVE --->
		<cfif structKeyExists(session, "fc") and structKeyExists(session.fc, "mfaPending")>
			<!--- mfa interstitial: render the owning directory's challenge / enrolment form instead of the login form --->
			<cfset stResult.ud = session.fc.mfaPending.ud />
			<cfset stResult.loginTypename = this.userdirectories[session.fc.mfaPending.ud].getMFAForm(userid=session.fc.mfaPending.userid) />
		<cfelseif len(stResult.ud)>
			<cfset stResult.loginTypename = application.security.getLoginForm(stResult.ud) />
		<cfelse>
			<!--- no user directory is available for this login: a notice is shown in place of a login form --->
			<cfset stResult.loginTypename = "farLogin" />
			<cfset bLoginUnavailable = true />
		</cfif>
		<cfset stResult.loginWebskin = "displayLogin" /><!--- Default login webskin to displayLogin --->
		
		<cfif findNoCase(application.url.webtop, stResult.loginReturnURL)>
			<!--- LOGGING INTO THE WEBTOP --->
			<cfif application.fapi.hasWebskin(stResult.loginTypename,"displayPageLoginWebtop")>
				<cfset stResult.loginWebskin = "displayPageLoginWebtop" />
			</cfif>
		<cfelse>
			<!--- LOGGING INTO THE PROJECTS SITE --->
			<cfif application.fapi.hasWebskin(stResult.loginTypename,"displayPageLoginProject")>
				<cfset stResult.loginWebskin = "displayPageLoginProject" />
			</cfif>
		</cfif>	
		
		<cfif bLoginUnavailable>
			<cfif checkPermission(type="farLogin", webskin="displayLoginUnavailable")>
				<cfset stResult.loginWebskin = "displayLoginUnavailable" />
			<cfelseif not len(stResult.message)>
				<!--- the notice webskin is not permitted to this visitor, so the login form's own message says it --->
				<cfset stResult.message = "Sign-in is not available at the moment. Please contact your administrator." />
			</cfif>
		</cfif>

		<!--- IF WE ARE NOT AUTHENTICATED --->
		<cfif not stResult.authenticated>

			<!--- LOOK FOR ANY FRAMEWORK SPECIFIC ERROR LOGIC --->
			<cfif structKeyExists(url, "error") and not len(stResult.message)>
				<cfif url.error eq "draft">
					<!--- TODO: i18n --->
					<cfset stResult.authenticated = false />
				    <cfset stResult.message = "This page is in draft. You are required to login." />
				</cfif>
				<cfif url.error eq "restricted">
					<!--- TODO: i18n --->
					<cfset stResult.authenticated = false />
				    <cfset stResult.message = "You have attempted to access a restricted area of the site that you do not have permission to view. You are required to login." />
				</cfif>
			</cfif>
			
			<!--- ARE WE LOGGING IN BECAUSE WE JUST LOGGED OUT? --->
			<cfif session.loginReturnURL contains "logout=1">
				<cfset application.security.logout() />
				<cfset stResult.authenticated = false />
			    <cfset stResult.message = "You have successfully logged out." />
			</cfif>		
		</cfif>
		
		<cfreturn stResult />
	</cffunction>
	

	<cffunction name="authenticate" access="public" output="false" returntype="struct" hint="Attempts to authenticate a user using each directory, and returns true if successful">
		<cfset var ud = "" />
		<cfset var stResult = structnew() />
		<cfset var udlist = structsort(this.userdirectories,"numeric","asc","seq") />
		<cfset var stMFA = structnew() />

		<cfimport taglib="/farcry/core/tags/farcry/" prefix="farcry" />

		<cfif isArray(udlist)>
			<cfset udlist = arrayToList(udlist) />
		</cfif>

		<!--- mfa interstitial: a pending second factor owns the login flow until verified, cancelled or expired --->
		<cfif structKeyExists(session, "fc") and structKeyExists(session.fc, "mfaPending")>
			<cfif structKeyExists(url, "mfacancel") or not isUDEnabled(session.fc.mfaPending.ud)>
				<!--- user chose to start over with fresh credentials, or the pending directory is no longer enabled for sign-in --->
				<cfset structDelete(session.fc, "mfaPending") />
			<cfelseif dateCompare(now(), session.fc.mfaPending.expires) gte 0>
				<cfset structDelete(session.fc, "mfaPending") />
				<cfset stResult.authenticated = false />
				<cfset stResult.message = "Your login expired. Please log in again." />
				<cfreturn stResult />
			<cfelse>
				<cfset stMFA = this.userdirectories[session.fc.mfaPending.ud].verifyMFA(userid=session.fc.mfaPending.userid) />
				<cfparam name="stMFA.verified" default="false" />
				<cfparam name="stMFA.reason" default="noSubmission" />
				<cfparam name="stMFA.message" default="" />

				<cfif stMFA.verified>
					<cfset stResult.userid = session.fc.mfaPending.userid />
					<cfset stResult.UD = session.fc.mfaPending.ud />
					<cfset structDelete(session.fc, "mfaPending") />
					<cfset login(userid=stResult.userid, ud=stResult.UD, bMFAVerified=true, mfaMethod=(structKeyExists(stMFA, "method") ? stMFA.method : "")) />
					<cfset stResult.authenticated = true />
					<cfset stResult.message = "" />
				<cfelseif structKeyExists(stMFA, "skipped") and stMFA.skipped>
					<!--- grace-period skip: a mandatory but not-yet-enrolled user defers enrolment until the deadline; log in without a second factor --->
					<cfset stResult.userid = session.fc.mfaPending.userid />
					<cfset stResult.UD = session.fc.mfaPending.ud />
					<cfset structDelete(session.fc, "mfaPending") />
					<cfset login(userid=stResult.userid, ud=stResult.UD) />
					<cfset logSecurityEvent(event="mfaGraceSkipped", message="second factor enrolment skipped during grace period", userid="#stResult.userid#_#stResult.UD#") />
					<farcry:logevent type="security" event="mfaGraceSkipped" userid="#stResult.userid#_#stResult.UD#" notes="grace skip" />
					<cfset stResult.authenticated = true />
					<cfset stResult.message = "" />
				<cfelse>
					<!--- pass the factor context (reason, message, recovery codes to display) through to the webskin --->
					<cfset stResult = duplicate(stMFA) />
					<cfset structDelete(stResult, "verified") />
					<cfset stResult.authenticated = false />
					<cfset stResult.mfaPending = true />

					<!--- these are not failed attempts: noSubmission (just rendering the form), recoveryCodes
					      (post-enrolment display step), mfaUnavailable (infrastructure fault), noCandidate
					      (the enrolment session expired) and passkeyUnavailable (passkeys turned off for the
					      site mid-login; nothing was verified) - none should count toward lockout --->
					<cfif not listFindNoCase("noSubmission,recoveryCodes,mfaUnavailable,noCandidate,emailCodeSent,codeExpired,passkeyUnavailable", stMFA.reason)>
						<cfset session.fc.mfaPending.attempts = session.fc.mfaPending.attempts + 1 />
						<cfset logSecurityEvent(event="mfaFailed", level="warning", message="second factor failed", userid="#session.fc.mfaPending.userid#_#session.fc.mfaPending.ud#", stFields={ reason=stMFA.reason, method=(structKeyExists(stMFA, "method") ? stMFA.method : "unknown") }) />
						<farcry:logevent type="security" event="mfaFailed" userid="#session.fc.mfaPending.userid#_#session.fc.mfaPending.ud#" notes="#stMFA.reason#" />

						<cfif (structKeyExists(stMFA, "bLocked") and stMFA.bLocked) or session.fc.mfaPending.attempts gte int(application.fapi.getConfig("general", "loginAttemptsAllowed", 5))>
							<cfset logSecurityEvent(event="mfaLocked", level="warning", message="second factor locked", userid="#session.fc.mfaPending.userid#_#session.fc.mfaPending.ud#") />
							<farcry:logevent type="security" event="mfaLocked" userid="#session.fc.mfaPending.userid#_#session.fc.mfaPending.ud#" notes="too many second factor failures" />
							<cfset structDelete(session.fc, "mfaPending") />
							<cfset structDelete(stResult, "mfaPending") />
							<cfset stResult.message = "Your account has been locked due to a high number of failed logins. It will be unlocked automatically in #application.fapi.getConfig("general", "loginAttemptsTimeOut")# minutes." />
						</cfif>
					</cfif>
				</cfif>
				<cfreturn stResult />
			</cfif>
		</cfif>

		<cfloop list="#udlist#" index="ud">
			<!--- a directory that is not enabled for sign-in is not asked to authenticate --->
			<cfif not isUDEnabled(ud)>
				<cfcontinue />
			</cfif>

			<!--- Authenticate user --->
			<cfset stResult = this.userdirectories[ud].authenticate(argumentCollection="#arguments#") />
			
			<cfif structkeyexists(stResult,"authenticated")>
				<!--- This allows your userdirectory check multiple user directories and pass back the successfull one. --->
				<cfparam name="stResult.UD" default="#ud#" />

				<!--- a directory may answer for another one: that directory has to be enabled for sign-in as well --->
				<cfif stResult.authenticated and not isUDEnabled(stResult.UD)>
					<cfset stResult.authenticated = false />
					<cfset stResult.message = "This sign-in method is not available." />
					<cfset stResult.reason = "directoryNotEnabled" />
				</cfif>
				
				<cfif not stResult.authenticated>
					<farcry:logevent type="security" event="loginfailed" userid="#stResult.userid#_#stResult.UD#" notes="#stResult.message#" />
					<!--- mirror to the diagnostic stream for ops visibility + alarms --->
					<cfset logSecurityEvent(event="loginfailed", level="warning", message="login failed", userid="#stResult.userid#_#stResult.UD#", stFields={ reason=(structKeyExists(stResult, "reason") ? stResult.reason : "unknown") }) />
					<cfbreak />
				</cfif>
				
				<!--- SUCCESS - before any session is established, the directory may require a second factor --->
				<cfif this.userdirectories[stResult.UD].requiresMFA(userid=stResult.userid)>
					<cfparam name="session.fc" default="#structnew()#" />
					<cfset session.fc.mfaPending = {
						userid = stResult.userid,
						ud = stResult.UD,
						expires = dateAdd("n", int(application.fapi.getConfig("security", "mfaChallengeTimeout", 10)), now()),
						attempts = 0,
						context = this.userdirectories[stResult.UD].issueMFAChallenge(userid=stResult.userid)
					} />
					<cfset logSecurityEvent(event="mfaChallenged", message="second factor challenged", userid="#stResult.userid#_#stResult.UD#") />
					<cfset stResult.authenticated = false />
					<cfset stResult.mfaPending = true />
					<cfset stResult.message = "" />
					<cfbreak />
				</cfif>

				<!--- SUCCESS - log in user --->
				<cfset login(userid=stResult.userid,ud=stResult.UD) />

				<!--- Return 'success' --->
				<cfbreak />
			</cfif>
		</cfloop>
		
		<!--- Returning an empty struct indicates that no authentication attempt was detected --->
		<cfreturn stResult />
	</cffunction>

	<cffunction name="login" access="public" returntype="void" description="Logs in the specified user" output="false">
		<cfargument name="userid" type="string" required="true" hint="The UD specific user id" />
		<cfargument name="ud" type="string" required="true" hint="The user directory" />
		<cfargument name="bMFAVerified" type="boolean" required="false" default="false" hint="True when this login completed a verified second factor" />
		<cfargument name="mfaMethod" type="string" required="false" default="" hint="The verified second factor (passkey, totp, recoveryCode) when bMFAVerified is true; empty otherwise" />
		
		<cfset var groups = "" />
		<cfset var aUserGroups = arraynew(1) />
		<cfset var i = 0 />
		<cfset var oProfile = createObject("component", application.stcoapi["dmProfile"].packagePath) />
		<cfset var stDefaultProfile = structnew() />
		<cfset var roles = "" />

		<!--- a user directory that is not enabled for sign-in cannot establish a session --->
		<cfif not isUDEnabled(arguments.ud)>
			<cfset logSecurityEvent(event="loginRefused", level="warning", message="login refused", userid="#arguments.userid#_#arguments.ud#", stFields={ reason="directoryNotEnabled" }) />
			<farcry:logevent type="security" event="loginRefused" userid="#arguments.userid#_#arguments.ud#" notes="directoryNotEnabled" />
			<cfthrow type="security.directoryNotEnabled" message="This user directory is not enabled for sign-in." />
		</cfif>

		<!--- Get user groups and convert them to Farcry roles --->
		<cfset aUserGroups = this.userdirectories[arguments.ud].getUserGroups(arguments.userid) />
		<cfloop from="1" to="#arraylen(aUserGroups)#" index="i">
			<cfset groups = listappend(groups,"#aUserGroups[i]#_#arguments.ud#") />
		</cfloop>
		
		<cfset roles = this.factory.role.groupsToRoles(groups) />
		<cfif not isUDWebtopEnabled(arguments.ud)>
			<!--- this directory does not hold webtop access here: the session keeps its other roles, without the ones that grant it --->
			<cfset roles = removeWebtopRoles(roles) />
		</cfif>

		<!--- New structure --->
		<cfset session.security.userid = "#arguments.userid#_#arguments.ud#" />
		<cfset session.security.roles = roles />
		
		<!--- Get users profile --->
		<cfset session.dmProfile = oProfile.getProfile(userName=arguments.userid,ud=arguments.ud) />
		<cfset session.dmProfile.lastLogin = now() />
		<cfset stDefaultProfile = this.userdirectories[arguments.ud].getProfile(arguments.userid,duplicate(session.dmProfile)) />
		<cfparam name="stDefaultProfile.override" default="false" />
		<cfif not session.dmProfile.bInDB>
			<cfset structappend(session.dmProfile,stDefaultProfile,stDefaultProfile.override) />

			<cfset session.dmProfile.userdirectory = arguments.ud />
			<cfset session.dmProfile.username = "#arguments.userid#_#arguments.ud#" />
			<cfset session.dmprofile = oProfile.createProfile(session.dmprofile) />
			
			<!--- Go and get it again now its in the db --->
			<cfset stDefaultProfile = this.userdirectories[arguments.ud].getProfile(userid=arguments.userid,stCurrentProfile=session.dmProfile) />
			<cfparam name="stDefaultProfile.override" default="false" />
			<cfset structappend(session.dmProfile,stDefaultProfile,stDefaultProfile.override) />
		<cfelseif stDefaultProfile.override>
			<cfset structappend(session.dmProfile,stDefaultProfile,true) />
		</cfif>
		<cfif not structKeyExists(session, "impersonator")>
			<cfset oProfile.setData(stProperties=session.dmProfile, bAudit=false) />
		</cfif>
	
		<!--- i18n: find out this locale's writing system direction using our special psychic powers --->
        <cfif application.i18nUtils.isBIDI(session.dmProfile.locale)>
            <cfset session.writingDir = "rtl" />
        <cfelse>
            <cfset session.writingDir = "ltr" />
        </cfif>
		
        <!--- i18n: final bit, grab user language from locale, tarts up html tag --->
        <cfset session.userLanguage = left(session.dmProfile.locale,2) />
		
		<!--- Admin flag --->
		<cfset session.fc.mode.bAdmin = checkPermission(permission="Admin") />
		
		<!--- /DEPRECATED --->
		
		<!--- First login flag --->
		<cfif not structKeyExists(session, "impersonator") and (
				(structkeyexists(session.dmProfile,"bDefaultObject") and session.dmProfile.bDefaultObject) 
				or (structkeyexists(session.dmProfile,"bInDB") and not session.dmProfile.bInDB) 
				or session.dmProfile.datetimeCreated eq session.dmProfile.datetimeLastUpdated
			)>
			
			<cfset session.security.firstlogin = true />
			
			<!--- DEPRECATED --->
			<cfset session.firstlogin = true />
		<cfelse>
			<cfset session.security.firstlogin = false />
			
			<!--- DEPRECATED --->
			<cfset session.firstLogin = false />
		</cfif>

		<cfset sessionRotate()>

		<!--- security breadcrumb to the diagnostic stream (visibility + alarms), independent of the isAuditTurnedOn db gate --->
		<cfif structKeyExists(session, "impersonator")>
			<cfset logSecurityEvent(event="impersonatedby", message="impersonation", userid=session.security.userid, stFields={ impersonator=session.impersonator }) />
		<cfelse>
			<cfset logSecurityEvent(event="login", userid=session.security.userid, stFields={ first=session.security.firstlogin, mfa=arguments.bMFAVerified, mfaMethod=arguments.mfaMethod }) />
			<cfif arguments.mfaMethod eq "recoveryCode">
				<!--- signing in with a backup code is a notable signal (the primary factor was unavailable); surface it distinctly above the routine login event so alarms can key on it --->
				<cfset logSecurityEvent(event="mfaRecoveryUsed", level="warning", message="signed in with a recovery code", userid=session.security.userid) />
			</cfif>
		</cfif>


		<cfif application.fapi.getConfig('general','isAuditTurnedOn',1)>


			<!--- Log the result --->
			<cfif structKeyExists(session, "impersonator")>
				<farcry:logevent type="security" event="impersonatedby" userid="#session.security.userid#" notes="#session.impersonator#" />
			<cfelseif session.firstLogin>
				<farcry:logevent type="security" event="login" userid="#session.security.userid#" notes="First login" />
			<cfelse>
				<farcry:logevent type="security" event="login" userid="#session.security.userid#" />
			</cfif>
		<cfelse>
			<!--- Log the result --->
			<cfset var stSessionLog = application.fapi.getNewContentObject(typename="farSessionLog") />
			
			<cfif structKeyExists(session, "impersonator")>
				<cfset stSessionLog.event = "impersonating" />
			<cfelse>
				<cfset stSessionLog.event = "login" />
			</cfif>
			<cfset stSessionLog.label = '#stSessionLog.event# - #session.dmProfile.firstname# #session.dmProfile.lastname#' />
			<cfset stSessionLog.profileID = session.dmProfile.objectid />
			<cfset stSessionLog.jsonProfile = serializeJSON(session.dmProfile) />
			<cfset stSessionLog.ipAddress = '#cgi.REMOTE_ADDR#' />
			<cfset application.fapi.setData(stProperties="#stSessionLog#") />
			
		</cfif>
	</cffunction>

	<cffunction name="logout" access="public" output="false" returntype="void" hint="" bDocument="true">


		<!--- Log the result --->
		<cfset var stSessionLog = application.fapi.getNewContentObject(typename="farSessionLog") />
		
		<cfset stSessionLog.event = "logout" />

		<cfif structKeyExists(session, "dmProfile")>
			<cfset stSessionLog.label = '#stSessionLog.event# - #session.dmProfile.firstname# #session.dmProfile.lastname#' />
			<cfset stSessionLog.profileID = session.dmProfile.objectid />
			<cfset stSessionLog.jsonProfile = serializeJSON(session.dmProfile) />
		</cfif>
		<cfset stSessionLog.ipAddress = '#cgi.REMOTE_ADDR#' />
		<cfset application.fapi.setData(stProperties="#stSessionLog#") />


		<!--- security breadcrumb before session teardown --->
		<cfif structKeyExists(session, "security") and structKeyExists(session.security, "userid")>
			<cfset logSecurityEvent(event="logout", userid=session.security.userid) />
		</cfif>

		<!--- REMOVE SESSION STRUCTURES --->
		<cfset structdelete(session,"security") />
		<cfset structdelete(session,"dmProfile") />
		<cfset structdelete(session.fc,"mode") />
		<cfset structdelete(session.fc,"mfaPending") />
		
		<!--- DEPRECIATED VARIABLE --->
		<cfset structdelete(session,"dmSec") />

		<cfset sessionInvalidate()>

		<!--- Security has changed so we need to re-initialise our request.mode struct --->
		<cfset initRequestMode() />
	</cffunction>

	<cffunction name="logSecurityEvent" access="public" output="false" returntype="void" hint="Emits a security event to the diagnostic stream with the standard field shape (event, userid, ip). The farLog audit lane is separate (farcry:logevent tag).">
		<cfargument name="event" type="string" required="true" hint="Event code, lowerCamelCase, e.g. loginfailed / mfaFailed" />
		<cfargument name="level" type="string" required="false" default="information" hint="Log level: information / warning / error" />
		<cfargument name="userid" type="string" required="false" default="" hint="Framework qualified userid (userid_UD)" />
		<cfargument name="message" type="string" required="false" default="" hint="Human readable message; defaults to the event code" />
		<cfargument name="stFields" type="struct" required="false" default="#structnew()#" hint="Additional structured fields" />

		<cfset var stEventFields = duplicate(arguments.stFields) />

		<cfset stEventFields["event"] = arguments.event />
		<cfif len(arguments.userid)>
			<cfset stEventFields["userid"] = arguments.userid />
		</cfif>
		<cfset stEventFields["ip"] = cgi.REMOTE_ADDR />

		<cfif not len(arguments.message)>
			<cfset arguments.message = arguments.event />
		</cfif>

		<cfset application.fapi.logEvent(category="security", level=arguments.level, message=arguments.message, stFields=stEventFields) />
	</cffunction>




	<!--- CACHE FUNCTIONS - SHOULD ONLY BE ACCESSED BY CORE CODE --->
	<cffunction name="setCache" access="public" output="false" returntype="boolean" hint="Sets up the ermission cache structure">
		<cfargument name="role" type="uuid" required="true" hint="The role to cache" />
		<cfargument name="permission" type="uuid" required="false" hint="The permission to cache" />
		<cfargument name="object" type="string" required="false" default="" hint="The object to cache" />
		<cfargument name="webskin" type="string" required="false" default="" hint="The webskin to cache" />
		<cfargument name="right" type="numeric" required="true" hint="The right value to cache" />
		
		<cfif not structkeyexists(this.cache.roles,arguments.role)>
			<cfset this.cache.roles[arguments.role] = structnew() />
		</cfif>
		<cfif not structkeyexists(this.cache.roles[arguments.role],"permissions")>
			<cfset this.cache.roles[arguments.role].permissions = structnew() />
		</cfif>
		<cfif not structkeyexists(this.cache.roles[arguments.role],"barnacles")>
			<cfset this.cache.roles[arguments.role].barnacles = structnew() />
		</cfif>
		<cfif not structkeyexists(this.cache.roles[arguments.role],"webskins")>
			<cfset this.cache.roles[arguments.role].webskins = structnew() />
		</cfif>
		
		<cfif isvalid("uuid",arguments.object) and isvalid("uuid",arguments.permission)>
			<cfset this.cache.roles[arguments.role].barnacles[arguments.object][arguments.permission] = arguments.right />
		<cfelseif len(arguments.webskin)>
			<cfset this.cache.roles[arguments.role].webskins[arguments.webskin] = arguments.right />
		<cfelseif isvalid("uuid",arguments.permission)>
			<cfset this.cache.roles[arguments.role].permissions[arguments.permission] = arguments.right />
		<cfelse>
			<cfthrow message="setCache requires the permission or webskin argument" />
		</cfif>
		
		<cfreturn arguments.right />
	</cffunction>

	<cffunction name="isCached" access="public" output="false" returntype="boolean" hint="Returns true if the right is cached">
		<cfargument name="role" type="uuid" required="true" hint="The role to find" />
		<cfargument name="permission" type="uuid" required="false" hint="The permission to find" />
		<cfargument name="object" type="string" required="false" default="" hint="The object to find" />
		<cfargument name="webskin" type="string" required="false" default="" hint="The webskin to cache" />
		
		<cfif isvalid("uuid",arguments.object) and isvalid("uuid",arguments.permission)>
			<cfreturn structkeyexists(this.cache.roles,arguments.role) and structkeyexists(this.cache.roles[arguments.role],"barnacles") and structkeyexists(this.cache.roles[arguments.role].barnacles,arguments.object) and structkeyexists(this.cache.roles[arguments.role].barnacles[arguments.object],arguments.permission) />
		<cfelseif len(arguments.webskin)>
			<cfreturn structkeyexists(this.cache.roles,arguments.role) and structkeyexists(this.cache.roles[arguments.role],"webskins") and structkeyexists(this.cache.roles[arguments.role].webskins,arguments.webskin) />
		<cfelseif isvalid("uuid",arguments.permission)>
			<cfreturn structkeyexists(this.cache.roles,arguments.role) and structkeyexists(this.cache.roles[arguments.role],"permissions") and structkeyexists(this.cache.roles[arguments.role].permissions,arguments.permission) />
		<cfelse>
			<cfthrow message="isCached requires the permission or webskin argument" />
		</cfif>
	</cffunction>
	
	<cffunction name="getCache" access="public" output="false" returntype="boolean" hint="Returns the cached right. Doesn't error check.">
		<cfargument name="role" type="uuid" required="true" hint="The role to retrieve" />
		<cfargument name="permission" type="uuid" required="false" hint="The permission to retrieve" />
		<cfargument name="object" type="string" required="false" default="" hint="The object to retrieve" />
		<cfargument name="webskin" type="string" required="false" default="" hint="The webskin to cache" />
		
		<cfif isvalid("uuid",arguments.object) and isvalid("uuid",arguments.permission)>
			<cfreturn this.cache.roles[arguments.role].barnacles[arguments.object][arguments.permission] />
		<cfelseif len(arguments.webskin)>
			<cfreturn this.cache.roles[arguments.role].webskins[arguments.webskin] />
		<cfelseif isvalid("uuid",arguments.permission)>
			<cfreturn this.cache.roles[arguments.role].permissions[arguments.permission] />
		<cfelse>
			<cfthrow message="getCache requires the permission or webskin argument" />
		</cfif>
	</cffunction>
	
	<cffunction name="deleteCache" access="public" output="false" returntype="void" hint="Deletes the specified cache. Doesn't error check.">
		<cfargument name="role" type="uuid" required="true" hint="The role to find" />
		<cfargument name="permission" type="string" required="false" default="" hint="The permission to find" />
		<cfargument name="object" type="string" required="false" default="" hint="The object to find" />
		<cfargument name="webskin" type="string" required="false" default="" hint="The webskin to cache" />
		
		<cfif not structkeyexists(this.cache.roles,arguments.role)>
			<cfset this.cache.roles[arguments.role] = structnew() />
			<cfset this.cache.roles[arguments.role].barnacles = structnew() />
			<cfset this.cache.roles[arguments.role].permissions = structnew() />
			<cfset this.cache.roles[arguments.role].webskins = structnew() />
		</cfif>
		
		<cfif isvalid("uuid",arguments.object) and isvalid("uuid",arguments.permission)>
			<!--- Remove barnacle --->
			<cfset structdelete(this.cache.roles[arguments.role].barnacles[arguments.object],arguments.permission) />
		<cfelseif isvalid("uuid",arguments.object)>
			<!--- Remove object --->
			<cfset structdelete(this.cache.roles[arguments.role].barnacles,arguments.object) />
		<cfelseif isvalid("uuid",arguments.permission)>
			<!--- Remove permission --->
			<cfif structkeyexistse(this.cache.roles[arguments.role].permissions,arguments.permission)>
				<!--- Remove permission from general permissions --->
				<cfset structdelete(this.cache.roles[arguments.role].permissions,arguments.permission) />
			<cfelse>
				<!--- Remove permission from all objects --->
				<cfloop collection="#this.cache.roles[arguments.role].barnacles#" item="arguments.object">
					<cfif structkeyexists(this.cache.roles[arguments.role].barnacles[arguments.object],arguments.permission)>
						<cfset structdelete(this.cache.roles[arguments.role].barnacles[arguments.object],arguments.permission) />
					</cfif>
				</cfloop>
			</cfif>
		<cfelseif len(arguments.webskin)>
			<!--- Remove webskin --->
			<cfset structdelete(this.cache.roles[arguments.role].webskins,arguments.webskin) />
		<cfelse>
			<!--- If only the role was provided, clear the entire role --->
			<cfset structclear(this.cache.roles[arguments.role].barnacles) />
			<cfset structclear(this.cache.roles[arguments.role].permissions) />
			<cfset structclear(this.cache.roles[arguments.role].webskins) />
		</cfif>
	</cffunction>
	
	
	<cffunction name="getLookup" access="public" output="false" returntype="string" hint="Returns the objectid for a specified label">
		<cfargument name="role" type="string" required="false" default="" hint="The title of the role to lookup" />
		<cfargument name="permission" type="string" required="false" default="" hint="The title of the permission to lookup" />
		
		<cfif len(arguments.role) and structkeyexists(this.cache.rolelookup,arguments.role)>
			<cfreturn this.cache.rolelookup[arguments.role] />
		<cfelseif len(arguments.permission) and structkeyexists(this.cache.permissionlookup,arguments.permission)>
			<cfreturn this.cache.permissionlookup[arguments.permission] />
		</cfif>
		
		<cfreturn "" />
	</cffunction>
	
	<cffunction name="hasLookup" access="public" output="false" returntype="boolean" hint="Returns true if the lookup is cached">
		<cfargument name="role" type="string" required="false" default="" hint="The title of the role to lookup" />
		<cfargument name="permission" type="string" required="false" default="" hint="The title of the permission to lookup" />
		
		<cfif len(arguments.role)>
			<cfreturn structkeyexists(this.cache.rolelookup,arguments.role) />
		<cfelseif len(arguments.permission)>
			<cfreturn structkeyexists(this.cache.permissionlookup,arguments.permission) />
		</cfif>
		
		<cfreturn false />
	</cffunction>
	
	<cffunction name="setLookup" access="public" output="false" returntype="uuid" hint="Stores an objectid for a specified label">
		<cfargument name="role" type="string" required="false" default="" hint="The title of the role to lookup" />
		<cfargument name="permission" type="string" required="false" default="" hint="The title of the permission to lookup" />
		<cfargument name="objectid" type="uuid" required="true" hint="The objectid of the item to store" />
		
		<cfif len(arguments.role)>
			<cfset this.cache.rolelookup[arguments.role] = arguments.objectid />
		<cfelse>
			<cfset this.cache.permissionlookup[arguments.permission] = arguments.objectid />
		</cfif>
		
		<cfreturn arguments.objectid />
	</cffunction>
	
	<cffunction name="removeLookup" access="public" output="false" returntype="void" hint="Removes the specified objectid or label">
		<cfargument name="role" type="string" required="false" default="" hint="The title of the role to lookup" />
		<cfargument name="permission" type="string" required="false" default="" hint="The title of the permission to lookup" />
		
		<cfset var i = 0 />
		
		<cfif len(arguments.role)>
			<cfif isvalid("uuid",arguments.role)>
				<cfloop collection="#this.cache.rolelookup#" item="i">
					<cfif this.cache.rolelookup[i] eq arguments.role>
						<cfset structdelete(this.cache.rolelookup,i) />
						<cfbreak />
					</cfif>
				</cfloop>
			<cfelse>
				<cfset this.cache.rolelookup[arguments.role] = arguments.objectid />
			</cfif>
		<cfelse>
			<cfif isvalid("uuid",arguments.permission)>
				<cfloop collection="#this.cache.permissionlookup#" item="i">
					<cfif this.cache.permissionlookup[i] eq arguments.permission>
						<cfset structdelete(this.cache.permissionlookup,i) />
						<cfbreak />
					</cfif>
				</cfloop>
			<cfelse>
				<cfset this.cache.permissionlookup[arguments.permission] = arguments.objectid />
			</cfif>
		</cfif>
	</cffunction>
	
	
	<cffunction name="defaultRequestMode" access="public" output="false" hint="Default the request.mode struct">

		<!--- init request.mode with defaults --->
		<cfset request.mode = {
			debug			= 0,
			livecombine		= 0,
			design 			= 0,
			flushcache 		= 0,
			rebuild 		= "auto",
			showdraft 		= 0,
			ajax 			= 0,
			tracewebskins 	= 0,
			profile 		= 0,
			bDeveloper 		= 0,
			showcontainers 	= 0,
			showtables 		= 0,
			showerror 		= 0,
			showdebugoutput	= 0,
			bAdmin 			= 0,
			lValidStatus	= "approved"
		} />

	</cffunction>

	<cffunction name="initRequestMode" access="public" output="false" returntype="struct" hint="Sets up the request.mode struct and other request settings based on the current users security permissions">
		<cfargument name="stURL" type="struct" required="true" default="#url#" hint="Reference to the URL struct" />
		
		<cfset var thisvar = "" />
		<cfset var urlvar = "" />
		<cfset var sessionmodes = "bAdmin,designmode:design,flushcache,showdraft,debug,livecombine" />
		<cfset var requestmodes = "profile,tracewebskins,bShowTray" />
		
		<cfset request.fc.bShowTray = true />
		<cfset request.fc.okToCache = true />
		
		<cfif isdefined("session")>
			<!--- init session.fc.mode with defaults --->
			<cfparam name="session.fc" default="#structnew()#" />
		</cfif>
		
		<!--- normalize bdebug --->
		<cfif structkeyexists(arguments.stURL,"bDebug")>
			<cfset arguments.stURL.debug = arguments.stURL.bDebug />
		</cfif>
		
		<cfif isdefined("session")>
			<!--- session modes --->
			<cfloop list="#sessionmodes#" index="thisvar">
				<cfset urlvar = listfirst(thisvar,":") />
				<cfset thisvar = listlast(thisvar,":") />
				
				<cfparam name="session.fc.mode.#thisvar#" default="0" />
				
				<cfif structkeyexists(arguments.stURL,urlvar) and arguments.stURL[urlvar] eq 0>
					<cfset request.mode[thisvar] = 0 />
					<cfset session.fc.mode[thisvar] = 0 />
				<cfelseif structkeyexists(arguments.stURL,urlvar) and ((arguments.stURL[urlvar] eq application.updateappkey AND application.updateappkey neq 1) or (request.mode.bAdmin and arguments.stURL[urlvar] eq 1))>
					<cfset request.mode[thisvar] = 1 />
					<cfset session.fc.mode[thisvar] = 1 />
				<cfelseif structKeyExists(session.fc.mode, thisvar)>
					<cfset request.mode[thisvar] = session.fc.mode[thisvar] />
				</cfif>
			</cfloop>
		</cfif>
		
		<!--- request only modes --->
		<cfloop list="#requestmodes#" index="thisvar">
			<cfset urlvar = listfirst(thisvar,":") />
			<cfset thisvar = listlast(thisvar,":") />
			
			<cfif structkeyexists(arguments.stURL,urlvar)>
				<cfif arguments.stURL[thisvar] eq 0>
					<cfset request.mode[thisvar] = 0 />
				<cfelseif (arguments.stURL[urlvar] eq application.updateappkey AND application.updateappkey neq 1) or (request.mode.bAdmin and arguments.stURL[urlvar] eq 1)>
					<cfset request.mode[thisvar] = 1 />
				</cfif>
			</cfif>
		</cfloop>
		
		<!--- rebuild options --->
		<cfif structkeyexists(arguments.stURL,"rebuild")>
			<cfif arguments.stURL.rebuild eq "page" or arguments.stURL.rebuild eq "page-#application.updateappkey#">
				<cfset request.mode.rebuild = "page" />
				<cfset request.mode.flushcache = 1 />
			<cfelseif arguments.stURL.rebuild eq "all" or arguments.stURL.rebuild eq "all-#application.updateappkey#">
				<cfset request.mode.rebuild = "all" />
				<cfset application.fc.lib.objectbroker.init(bFlush=true) />
			</cfif>
		</cfif>
		
		<!--- set valid status for content --->
		<cfif request.mode.showdraft>
			<cfset request.mode.lValidStatus = "draft,pending,approved" />
		</cfif>
		<cfset request.lValidStatus = request.mode.lValidStatus />
		
		<!--- ajax mode --->
		<cfif (structKeyExists(arguments.stURL,"ajaxmode") AND isBoolean(listlast(arguments.stURL.ajaxmode)) AND listlast(arguments.stURL.ajaxmode))
            OR (structKeyExists(form, "ajaxmode") AND isBoolean(listlast(form.ajaxmode)) AND listlast(form.ajaxmode))>
			<cfset request.mode.ajax = 1 />
		</cfif>
		
		<cfreturn application.fapi.success() />
	</cffunction>
	
</cfcomponent>